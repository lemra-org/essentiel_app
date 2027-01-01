import 'dart:async';
import 'dart:io';
import 'dart:ui' show PointerDeviceKind;

import 'package:essentiel/about.dart';
import 'package:essentiel/env.dart';
import 'package:essentiel/theme.dart';
import 'package:essentiel/preferences.dart';
import 'package:essentiel/game/cards.dart';
import 'package:essentiel/game/filter_chips.dart';
import 'package:essentiel/game/play_card.dart';
import 'package:essentiel/game/play_deck.dart';
import 'package:essentiel/game/reading_view.dart';
import 'package:essentiel/game/swipe.dart';
import 'package:essentiel/resources/category.dart';
import 'package:essentiel/resources/layout.dart';
import 'package:essentiel/resources/palette.dart';
import 'package:essentiel/services/backend_api_service.dart';
import 'package:essentiel/services/card_cache.dart';
import 'package:essentiel/services/card_snapshot.dart';
import 'package:essentiel/utils.dart';
import 'package:flutter/foundation.dart' show kIsWeb, setEquals;
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';
import 'package:shake/shake.dart';
import 'package:shared_preferences/shared_preferences.dart';

// French error messages for refresh failures
const _errorNoNetwork =
    "Pas de connexion réseau. Veuillez vérifier votre connexion.";
const _errorTimeout =
    "Le chargement des questions a expiré. Réessayez plus tard.";
const _errorAccess = "Impossible d'accéder à la feuille de calcul.";
const _errorGeneric = "Erreur lors du chargement des questions.";

// How long the first load waits for the server before showing the saved cards
const _serverPatience = Duration(seconds: 3);
// How often to try the server again while showing saved cards
const _retryInterval = Duration(seconds: 30);

// The filters that are not categories
const _forParents = 'Parents';
const _forCouples = 'Couples';

class Game extends StatefulWidget {
  const Game({super.key});

  @override
  State<Game> createState() => GameState();
}

class GameState extends State<Game> {
  List<EssentielCardData>? _rawCardsData;
  List<QuestionCategory> _categoryList = [];
  Set<String> _categoryListFilter = {};
  Object? _errorWhileLoadingData;
  bool _isRefreshing = false;

  final _deck = PlayDeck();
  // Changes with each card put on the table, to animate it
  int _deals = 0;
  bool _dealtBackwards = false;
  bool _reading = false;
  // Until the player has found out that cards can be swiped
  bool _showHint = false;

  // Loads can overlap (initial load and refresh): never apply an older one
  // over a newer one
  int _startedLoads = 0;
  int _appliedLoad = 0;
  // The cards on screen, to tell whether the server has anything new
  String? _shownSnapshot;
  // Running while the cards on screen may be outdated
  Timer? _retryTimer;
  bool _isRetrying = false;
  AppLifecycleListener? _lifecycleListener;
  ShakeDetector? _shakeDetector;

  /// The cards that can be drawn with the current filters
  @visibleForTesting
  List<EssentielCardData> get pool =>
      _filter(_categoryListFilter).toList(growable: false);

  @override
  void initState() {
    super.initState();
    // Connectivity is often back when the player returns to the app
    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        if (_retryTimer != null) _retry();
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await _fetchQuestionsFromSheets();
        final firstLaunch = await AppUtils.isFirstLaunch();
        if (mounted && firstLaunch) setState(() => _showHint = true);
      } catch (e) {
        setState(() {
          _errorWhileLoadingData = e;
          _rawCardsData = null;
        });
      }
    });

    // Only enable shake detection on native platforms (not web)
    // Web browsers have limited sensor access and require HTTPS + permissions
    if (!kIsWeb) {
      _shakeDetector = ShakeDetector.autoStart(onPhoneShake: (_) => _next());
    }
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    _lifecycleListener?.dispose();
    _shakeDetector?.stopListening();
    super.dispose();
  }

  Iterable<EssentielCardData> _filter(Set<String> filter) =>
      (_rawCardsData ?? const <EssentielCardData>[]).where(
        (card) =>
            filter.contains(card.category!.title) ||
            (filter.contains(_forParents) && card.isForParents) ||
            (filter.contains(_forCouples) && card.isForCouples),
      );

  void _next() {
    if (!mounted) return;
    final keys = pool.map(_cardKey).toList();
    if (keys.isEmpty || _deck.isExhausted && _deck.remaining(keys).isEmpty) {
      return;
    }
    setState(() {
      _deck.next(keys);
      _deals++;
      _dealtBackwards = false;
    });
  }

  void _previous() {
    if (!_deck.canGoBack) return;
    setState(() {
      _deck.previous();
      _deals++;
      _dealtBackwards = true;
      _showHint = false;
    });
  }

  void _shuffle() => setState(() {
    _deck.reset();
    _reading = false;
  });

  Future<void> _select(Set<String> filter) async {
    // There must be something left to draw: otherwise, back to everything
    if (_filter(filter).isEmpty) filter = _everything;
    // Nothing changes: keep the cards drawn so far
    if (setEquals(filter, _categoryListFilter)) return;
    setState(() {
      _categoryListFilter = filter;
      _deck.reset();
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(CATEGORY_FILTER_PREF_KEY, filter.toList());
  }

  Set<String> get _everything => {
    _forParents,
    _forCouples,
    for (final category in _categoryList) category.title!,
  };

  void _showError(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        // The theme's own text colour is dark on a dark theme
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: color,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _handleRefresh() async {
    // Prevent concurrent refresh operations
    if (_isRefreshing) return;

    setState(() => _isRefreshing = true);
    var failed = true;
    try {
      await _fetchQuestionsFromSheets(forceRefresh: true);
      failed = false;
    } on SocketException {
      _showError(_errorNoNetwork, Colors.red.shade800);
    } on TimeoutException {
      _showError(_errorTimeout, Colors.orange.shade900);
    } catch (e) {
      // Generic error (permission errors, malformed data, etc.)
      final message = e.toString().toLowerCase();
      _showError(
        message.contains('permission') || message.contains('access')
            ? _errorAccess
            : _errorGeneric,
        Colors.red.shade800,
      );
    } finally {
      // The reload failed if the server is still needed: get the cards later
      if (failed) _retryLater();
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  Future<CardSnapshot> _fetchFromServer({
    bool forceRefresh = false,
    bool bypassHttpCache = false,
  }) =>
      // Credentials for Google Sheets stay on the server
      BackendApiService(baseUrl: Env.value!.backendApiUrl).fetchSnapshot(
        forceRefresh: forceRefresh,
        bypassHttpCache: bypassHttpCache,
      );

  /// Loads the cards and deals them. A forced refresh throws if the server
  /// cannot be reached; otherwise saved cards are shown in the meantime.
  Future<void> _fetchQuestionsFromSheets({bool forceRefresh = false}) async {
    final load = ++_startedLoads;
    final fetch = _fetchFromServer(forceRefresh: forceRefresh);

    CardSnapshot snapshot;
    var fromServer = true;
    var stillWaiting = false;
    try {
      snapshot = await (forceRefresh ? fetch : fetch.timeout(_serverPatience));
    } catch (e) {
      if (forceRefresh) {
        // A newer load already succeeded: this failure no longer matters
        if (load < _appliedLoad) return;
        rethrow;
      }
      debugPrint('Showing saved cards, as the server did not answer: $e');
      snapshot = await CardCache.load();
      fromServer = false;
      stillWaiting = e is TimeoutException;
    }

    final prefs = await SharedPreferences.getInstance();
    if (!mounted || load < _appliedLoad) return;
    if (fromServer) {
      _appliedLoad = load;
      _stopRetrying();
    }

    setState(() {
      _errorWhileLoadingData = null;
      _applySnapshot(snapshot, prefs);
    });

    if (fromServer) {
      await _save(snapshot);
      return;
    }
    _retryLater();
    // Take the late answer only now, that there is a deck for it to update
    if (stillWaiting) {
      fetch.then(
        (fresh) => _update(fresh, load),
        onError: (e) => debugPrint('The server did not answer: $e'),
      );
    }
  }

  Future<void> _save(CardSnapshot snapshot) async {
    try {
      await CardCache.save(snapshot);
    } catch (e) {
      debugPrint('Could not save the cards for offline use: $e');
    }
  }

  void _applySnapshot(CardSnapshot snapshot, SharedPreferences prefs) {
    final categories = snapshot.registerCategories();
    _shownSnapshot = snapshot.encode();
    _categoryList = categories;
    _rawCardsData = snapshot.buildCards();
    final saved = prefs.getStringList(CATEGORY_FILTER_PREF_KEY);
    // All categories selected by default
    _categoryListFilter = saved == null || saved.isEmpty
        ? _everything
        : saved.toSet();
    // The card being discussed stays on the table
    _deck.retain(_rawCardsData!.map(_cardKey).toSet());
  }

  /// Takes newer cards from the server without disturbing the game
  Future<void> _update(CardSnapshot fresh, int load) async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || load < _appliedLoad) return;
    _appliedLoad = load;
    _stopRetrying();
    if (fresh.encode() != _shownSnapshot) {
      setState(() => _applySnapshot(fresh, prefs));
    }
    await _save(fresh);
  }

  /// What makes a card the same one from one version of the sheet to the next
  static String _cardKey(EssentielCardData card) =>
      '${card.category!.title}\n${card.question}';

  void _retryLater() {
    if (!mounted || _retryTimer != null) return;
    setState(() {
      _retryTimer = Timer.periodic(_retryInterval, (_) => _retry());
    });
  }

  void _stopRetrying() {
    if (_retryTimer == null) return;
    setState(() {
      _retryTimer!.cancel();
      _retryTimer = null;
    });
  }

  Future<void> _retry() async {
    // A reload asked by the player must not be overtaken
    if (_isRetrying || _isRefreshing) return;
    _isRetrying = true;
    final load = ++_startedLoads;
    try {
      await _update(await _fetchFromServer(bypassHttpCache: true), load);
    } catch (e) {
      debugPrint('The server is still out of reach: $e');
    } finally {
      _isRetrying = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    // Big web screens get bigger cards and text
    final large = context.largeSizes;
    // A phone in landscape has no height to spare
    final short = size.height < 500;
    // Filters go in a side column when there is room for one
    final wide = size.width >= 900 || (short && size.width > size.height);

    final currentKey = _deck.current;
    final current = currentKey == null
        ? null
        : _rawCardsData
              ?.where((card) => _cardKey(card) == currentKey)
              .firstOrNull;
    final reading = _reading && current != null;
    final tint = current?.category!.color!.withValues(alpha: 0.18);
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final background = scheme.surface;
    // The system bars' icons must contrast with the app
    final iconBrightness = dark ? Brightness.light : Brightness.dark;

    final header = Padding(
      padding: EdgeInsets.fromLTRB(16, short ? 2 : 10, 8, short ? 0 : 4),
      child: Row(
        children: [
          Image.asset(
            logoAsset(context),
            filterQuality: FilterQuality.medium,
            height: short ? 34 : (large ? 60 : 48),
            semanticLabel: 'Essentiel',
          ),
          // Running as long as the server could not be reached
          Expanded(
            child: _retryTimer != null && (wide || short)
                ? Center(child: OfflineBanner(large: large))
                : const SizedBox.shrink(),
          ),
          _buildMenu(),
        ],
      ),
    );

    final (essentials, others) = groupFilters([
      for (final category in _categoryList)
        _filterFor(category.title!, category.color!),
      if (_categoryList.isNotEmpty) ...[
        _filterFor(_forParents, const Color(0xFF8D6E63)),
        _filterFor(_forCouples, const Color(0xFFE91E63)),
      ],
    ]);
    // A line across the side column, or upright in the row of a phone
    final Widget separator = !wide
        ? const FilterSeparator(width: 4, height: 32)
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            // As wide as the column on a short screen, so that the next group
            // starts on a new line
            child: FilterSeparator(
              width: short ? double.infinity : 140,
              height: 4,
            ),
          );
    final filters = <Widget>[
      if (_categoryList.isNotEmpty)
        FilterToggle(
          filter: CardFilter(
            'Tout',
            dark ? inkOnBlack : ink,
            selected: _categoryListFilter.containsAll(_everything),
          ),
          onPressed: () => _select(_everything),
        ),
      for (final filter in essentials) _buildFilter(filter),
      if (essentials.isNotEmpty && others.isNotEmpty) separator,
      for (final filter in others) _buildFilter(filter),
    ];

    final table = RefreshIndicator(
      onRefresh: _handleRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: constraints.maxHeight,
            child: _buildTable(current, large: large, short: short),
          ),
        ),
      ),
    );

    return PopScope(
      // The back button leaves the reading view before it leaves the game
      canPop: !reading,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _reading = false);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(
              systemNavigationBarColor: reading
                  ? scheme.surfaceContainerLowest
                  : background,
              systemNavigationBarIconBrightness: iconBrightness,
            ),
        child: Scaffold(
          backgroundColor: background,
          body: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        tint ?? background.withValues(alpha: 0),
                        background.withValues(alpha: 0),
                      ],
                      radius: 0.9,
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    const _RainbowBar(),
                    header,
                    Expanded(
                      child: wide
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SizedBox(
                                  width: short ? 260 : 290,
                                  child: SingleChildScrollView(
                                    padding: const EdgeInsets.fromLTRB(
                                      24,
                                      8,
                                      12,
                                      16,
                                    ),
                                    child: Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      direction: short
                                          ? Axis.horizontal
                                          : Axis.vertical,
                                      children: filters,
                                    ),
                                  ),
                                ),
                                Expanded(child: table),
                              ],
                            )
                          : Column(
                              children: [
                                // A mouse must be able to drag the row too
                                ScrollConfiguration(
                                  behavior: ScrollConfiguration.of(context)
                                      .copyWith(
                                        dragDevices: {
                                          ...PointerDeviceKind.values,
                                        },
                                      ),
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 6,
                                    ),
                                    child: Row(spacing: 8, children: filters),
                                  ),
                                ),
                                if (_retryTimer != null && !short)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    child: OfflineBanner(large: large),
                                  ),
                                Expanded(child: table),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
              if (reading)
                Positioned.fill(
                  child: SwipeArea(
                    onNext: _next,
                    onPrevious: _previous,
                    child: ReadingView(
                      card: current,
                      onClose: () => setState(() => _reading = false),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  CardFilter _filterFor(String name, Color color) =>
      CardFilter(name, color, selected: _categoryListFilter.contains(name));

  Widget _buildFilter(CardFilter filter) => FilterToggle(
    filter: filter,
    onPressed: () =>
        _select(tapFilter(_categoryListFilter, filter.name, _everything)),
    onLongPress: () => _select(toggleFilter(_categoryListFilter, filter.name)),
  );

  Widget _buildMenu() => PopupMenuButton<VoidCallback>(
    tooltip: 'Menu',
    icon: Icon(Icons.menu, color: Theme.of(context).colorScheme.onSurface),
    color: Theme.of(context).colorScheme.surfaceContainerLowest,
    onSelected: (action) => action(),
    itemBuilder: (context) => [
      PopupMenuItem(
        value: _handleRefresh,
        child: const Text('Recharger les cartes'),
      ),
      if (_categoryList.isNotEmpty)
        PopupMenuItem(
          value: () => _select(_everything),
          child: const Text('Tout sélectionner'),
        ),
      PopupMenuItem(
        value: () => showPreferencesDialog(context),
        child: const Text('Préférences'),
      ),
      PopupMenuItem(
        value: () => showAppAboutDialog(context),
        child: const Text('À propos'),
      ),
    ],
  );

  /// The pile of cards and what to do with it, or why there is none
  Widget _buildTable(
    EssentielCardData? current, {
    required bool large,
    required bool short,
  }) {
    if (_errorWhileLoadingData != null) {
      return _Notice(
        'Une erreur s\'est produite. Merci de réessayer dans quelques instants.\n\n$_errorWhileLoadingData',
      );
    }
    if (_rawCardsData == null || _isRefreshing) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_rawCardsData!.isEmpty) {
      return const _Notice(
        'Aucune donnée trouvée pour initialiser le jeu. Merci de réessayer dans quelques instants.',
      );
    }
    final keys = pool.map(_cardKey).toList();
    if (keys.isEmpty && current == null) {
      return _Notice(
        'Aucune carte pour ces catégories.',
        action: 'Tout sélectionner',
        onAction: () => _select(_everything),
      );
    }

    final Widget face;
    if (current != null) {
      face = DealIn(
        key: ValueKey(_deals),
        fromLeft: _dealtBackwards,
        child: PlayCard(card: current, onNext: _next),
      );
    } else if (_deck.isExhausted) {
      face = BlankFace(
        children: [
          const Text(
            'Toutes les cartes ont été tirées',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 24),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _shuffle,
            child: const Text('Mélanger à nouveau'),
          ),
        ],
      );
    } else {
      face = BlankFace(
        onTap: _next,
        children: [
          FractionallySizedBox(
            widthFactor: 0.75,
            child: Image.asset(
              logoAsset(context),
              filterQuality: FilterQuality.medium,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            kIsWeb
                ? 'Touchez pour tirer une carte'
                : 'Touchez pour tirer une carte,\nou secouez votre téléphone',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      );
    }

    final left = _deck.remaining(keys).length;
    final counter = Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        Text(
          left > 1 ? '$left cartes restantes' : '$left carte restante',
          style: TextStyle(
            fontSize: 15,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        TextButton.icon(
          onPressed: _shuffle,
          icon: const Icon(Icons.shuffle, size: 20),
          label: const Text('Mélanger'),
        ),
      ],
    );

    return Column(
      children: [
        Expanded(
          child: SwipeArea(
            onNext: _next,
            onPrevious: _previous,
            child: CardPile(face: face, maxWidth: large ? 400 : 320),
          ),
        ),
        if (_showHint && current != null && !short)
          Padding(
            padding: const EdgeInsets.only(bottom: 8, left: 16, right: 16),
            child: Text(
              'Glissez la carte pour avancer ou revenir',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 12,
            children: [
              _RoundButton(
                icon: Icons.chevron_left,
                tooltip: 'Carte précédente',
                onPressed: _deck.canGoBack ? _previous : null,
              ),
              Flexible(
                child: FilledButton(
                  // Nothing left ahead: only shuffling helps
                  onPressed: _deck.isExhausted && left == 0 ? null : _next,
                  style: FilledButton.styleFrom(
                    minimumSize: Size(200, short ? 44 : 56),
                  ),
                  child: Text(
                    _deck.isStart ? 'Tirer une carte' : 'Carte suivante',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 19),
                  ),
                ),
              ),
              // No room for the counter's row on a short screen
              if (short)
                _RoundButton(
                  icon: Icons.shuffle,
                  tooltip: 'Mélanger',
                  onPressed: _shuffle,
                ),
              _RoundButton(
                icon: Icons.fullscreen,
                tooltip: 'Lire en grand',
                onPressed: current == null
                    ? null
                    : () => setState(() => _reading = true),
              ),
            ],
          ),
        ),
        if (!short) ...[const SizedBox(height: 6), counter],
        SizedBox(height: short ? 4 : 8),
      ],
    );
  }
}

class _RainbowBar extends StatelessWidget {
  const _RainbowBar();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final color in rainbow)
        Expanded(
          child: ColoredBox(color: color, child: const SizedBox(height: 6)),
        ),
    ],
  );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton.outlined(
      icon: Icon(icon, size: 28),
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        fixedSize: const Size(52, 52),
        backgroundColor: scheme.surfaceContainerLowest,
        foregroundColor: scheme.onSurface,
        side: BorderSide(
          color: scheme.onSurface.withValues(
            alpha: onPressed == null ? 0.3 : 1,
          ),
          width: 2,
        ),
      ),
    );
  }
}

/// A message in place of the cards
class _Notice extends StatelessWidget {
  const _Notice(this.message, {this.action, this.onAction});

  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, height: 1.6),
          ),
          if (action != null) ...[
            const SizedBox(height: 20),
            FilledButton(onPressed: onAction, child: Text(action!)),
          ],
        ],
      ),
    ),
  );
}

/// Tells the players that the cards may be outdated, and that it will fix itself
class OfflineBanner extends StatelessWidget {
  final bool large;

  const OfflineBanner({super.key, required this.large});

  @override
  Widget build(BuildContext context) {
    final fontSize = large ? 24.0 : 13.0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: Colors.amber.shade200,
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cloud_off, size: fontSize + 3, color: Colors.black87),
          const SizedBox(width: 6.0),
          Flexible(
            child: Text(
              'Hors ligne · mise à jour au retour du réseau',
              style: TextStyle(fontSize: fontSize, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}
