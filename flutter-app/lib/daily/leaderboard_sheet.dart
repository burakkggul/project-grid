import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/game_colors.dart';
import 'daily_session.dart';

/// Günün sıralaması (GDD 02 §3): ilk 100 ve oyuncunun etrafı.
Future<void> showLeaderboard(BuildContext context, DailySession session) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (context, scroll) =>
            _LeaderboardSheet(session: session, scroll: scroll),
      ),
    );

class _LeaderboardSheet extends StatefulWidget {
  const _LeaderboardSheet({required this.session, required this.scroll});

  final DailySession session;
  final ScrollController scroll;

  @override
  State<_LeaderboardSheet> createState() => _LeaderboardSheetState();
}

class _LeaderboardSheetState extends State<_LeaderboardSheet> {
  String _scope = 'global';
  late Future<Map<String, Object?>> _data = widget.session.leaderboard();

  void _setScope(String scope) => setState(() {
    _scope = scope;
    _data = widget.session.leaderboard(scope: scope);
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = GameColors.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${l10n.leaderboard} · '
                  '${l10n.puzzleNo(widget.session.puzzleNo)}',
                  style: GoogleFonts.nunito(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'global', label: Text(l10n.scopeGlobal)),
                  ButtonSegment(
                    value: 'country',
                    label: Text(l10n.scopeCountry),
                  ),
                ],
                selected: {_scope},
                showSelectedIcon: false,
                onSelectionChanged: (v) => _setScope(v.first),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder(
            future: _data,
            builder: (context, snap) {
              if (snap.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(l10n.offlineTitle),
                      TextButton(
                        onPressed: () => _setScope(_scope),
                        child: Text(l10n.retry),
                      ),
                    ],
                  ),
                );
              }
              final data = snap.data;
              if (data == null) {
                return const Center(child: CircularProgressIndicator());
              }
              return _list(context, data, colors, l10n);
            },
          ),
        ),
      ],
    );
  }

  Widget _list(
    BuildContext context,
    Map<String, Object?> data,
    GameColors colors,
    AppLocalizations l10n,
  ) {
    List<Map<String, Object?>> rows(String key) => [
      for (final r in (data[key] as List? ?? const []))
        (r as Map).cast<String, Object?>(),
    ];
    final top = rows('top');
    final around = rows('around');
    if (top.isEmpty) {
      return Center(child: Text(l10n.noPlayersYet));
    }
    // Oyuncu ilk listede yoksa altta kendi etrafı gösterilir.
    final meInTop = top.any((r) => r['me'] == true);
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    );
    return ListView(
      controller: widget.scroll,
      children: [
        for (final r in top) _Row(row: r, number: number, l10n: l10n),
        if (!meInTop && around.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Center(child: Text('⋯')),
          ),
          for (final r in around)
            if (!top.any(
              (t) =>
                  t['rank'] == r['rank'] &&
                  t['displayName'] == r['displayName'],
            ))
              _Row(row: r, number: number, l10n: l10n),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.row, required this.number, required this.l10n});

  final Map<String, Object?> row;
  final NumberFormat number;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    final me = row['me'] == true;
    final style = GoogleFonts.nunito(
      fontSize: 15,
      fontWeight: me ? FontWeight.w900 : FontWeight.w600,
      color: me ? colors.accent : colors.textPrimary,
    );
    final name = row['displayName'] as String? ?? '';
    return Container(
      color: me ? colors.accent.withValues(alpha: 0.08) : null,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      child: Row(
        children: [
          SizedBox(width: 44, child: Text('${row['rank']}', style: style)),
          Expanded(
            child: Text(
              me ? '$name (${l10n.you})' : name,
              style: style,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(number.format((row['score'] as num?) ?? 0), style: style),
        ],
      ),
    );
  }
}
