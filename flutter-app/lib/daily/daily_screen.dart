import 'dart:async';

import 'package:core/core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../board/cell_view.dart';
import '../l10n/app_localizations.dart';
import '../practice/practice_screen.dart';
import '../practice/score_records.dart';
import '../theme/game_colors.dart';
import 'daily_session.dart';
import 'format.dart';
import 'leaderboard_sheet.dart';
import 'share_text.dart';

/// Ana ekran (GDD 03 §2): günün bulmacası kartı, geri sayım, pratik.
class DailyScreen extends StatefulWidget {
  const DailyScreen({super.key, required this.session, this.records});

  final DailySession session;

  /// Pratik rekorları (pratik ekranına geçirilir).
  final ScoreRecords? records;

  @override
  State<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends State<DailyScreen> {
  DailySession get _s => widget.session;
  Timer? _tick;

  /// Uygulama öne gelince: gün değişmiş olabilir, bekleyen gönderim olabilir.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: () {
      if (_s.phase != DailyPhase.playing || _s.timeToNext == Duration.zero) {
        unawaited(_s.load());
      } else if (_s.submitState == SubmitState.pending) {
        unawaited(_s.submit());
      }
    },
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
    unawaited(_s.load());
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      // Gün döndü: yeni bulmaca.
      if (_s.timeToNext == Duration.zero && _s.phase != DailyPhase.loading) {
        unawaited(_s.load());
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    if (_s.phase == DailyPhase.ready) await _s.start();
    if (!mounted || _s.controller == null) return;
    if (_s.phase != DailyPhase.playing) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => PracticeScreen(daily: _s)),
    );
  }

  void _practice() => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => PracticeScreen(records: widget.records),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = GameColors.of(context);
    return ListenableBuilder(
      listenable: _s,
      builder: (context, _) {
        final streak =
            ((_s.result?['streak'] as Map?)?['current'] as num?)?.toInt() ?? 0;
        return Scaffold(
          backgroundColor: colors.bg,
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Row(
                  children: [
                    Text(
                      l10n.appTitle,
                      style: GoogleFonts.nunito(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: colors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    if (streak > 0)
                      Text(
                        '🔥 ${l10n.streakDays(streak)}',
                        style: GoogleFonts.nunito(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: colors.streak,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                _card(context, l10n, colors),
                const SizedBox(height: 12),
                if (_s.phase != DailyPhase.offline &&
                    _s.phase != DailyPhase.loading)
                  Center(
                    child: Text(
                      l10n.nextPuzzleIn(_hms(_s.timeToNext)),
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: colors.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _practice,
                        icon: const Icon(Icons.sports_esports_rounded),
                        label: Text(l10n.practice),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            _s.phase == DailyPhase.offline ||
                                _s.phase == DailyPhase.loading
                            ? null
                            : () => showLeaderboard(context, _s),
                        icon: const Icon(Icons.leaderboard_rounded),
                        label: Text(l10n.leaderboard),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _card(BuildContext context, AppLocalizations l10n, GameColors colors) {
    final title = GoogleFonts.nunito(
      fontSize: 13,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.2,
      color: colors.textSecondary,
    );
    final big = GoogleFonts.nunito(
      fontSize: 22,
      fontWeight: FontWeight.w900,
      color: colors.textPrimary,
    );
    final detail = GoogleFonts.nunito(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: colors.textSecondary,
    );
    final locale = Localizations.localeOf(context).toString();
    final List<Widget> body;
    switch (_s.phase) {
      case DailyPhase.loading:
        body = [
          const SizedBox(height: 24),
          const Center(child: CircularProgressIndicator()),
          const SizedBox(height: 24),
        ];
      case DailyPhase.offline || DailyPhase.error:
        body = [
          Text(
            _s.phase == DailyPhase.offline
                ? l10n.offlineTitle
                : l10n.dailyError,
            style: big,
          ),
          const SizedBox(height: 6),
          Text(l10n.offlineInfo, style: detail),
          const SizedBox(height: 16),
          FilledButton(onPressed: _s.load, child: Text(l10n.retry)),
        ];
      case DailyPhase.ready || DailyPhase.playing:
        final weekday = DateFormat.EEEE(locale)
            .format(DateTime.parse(_s.todayDate));
        final rule = ruleName(l10n, _s.rule);
        body = [
          Text(
            '${l10n.puzzleNo(_s.puzzleNo)} · ${weekday.toUpperCase()}',
            style: title,
          ),
          const SizedBox(height: 6),
          Text(l10n.dailyRule(rule), style: big),
          const SizedBox(height: 4),
          Text(ruleInfo(l10n, _s.rule), style: detail),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _play,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                textStyle: GoogleFonts.nunito(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              child: Text(
                _s.phase == DailyPhase.playing ? l10n.continueGame : l10n.play,
              ),
            ),
          ),
          if (_s.phase == DailyPhase.ready) ...[
            const SizedBox(height: 8),
            Center(child: Text(l10n.dailySubtitle, style: detail)),
          ],
        ];
      case DailyPhase.done:
        final r = _s.result!;
        final number = NumberFormat.decimalPattern(locale);
        final score = (r['score'] as num?)?.toInt();
        body = [
          Text(
            '${l10n.puzzleNo(_s.puzzleNo)} · ${l10n.todayDone.toUpperCase()}',
            style: title,
          ),
          const SizedBox(height: 8),
          if (score != null) ...[
            Center(
              child: Text(
                number.format(score),
                style: GoogleFonts.nunito(
                  fontSize: 44,
                  fontWeight: FontWeight.w900,
                  color: colors.textPrimary,
                  height: 1.1,
                ),
              ),
            ),
            const SizedBox(height: 4),
            ...dailyResultLines(
              context,
              r,
              strong: GoogleFonts.nunito(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
              ),
              detail: detail,
            ).map((w) => Center(child: w)),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => shareDaily(context, _s.entry!),
                icon: const Icon(Icons.share_rounded),
                label: Text(l10n.share),
              ),
            ),
          ],
        ];
    }
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1C2340).withValues(alpha: 0.06),
            offset: const Offset(0, 2),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_s.phase == DailyPhase.ready || _s.phase == DailyPhase.playing)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  CellView(cell: const Tile(2), size: 28),
                  const SizedBox(width: 6),
                  CellView(cell: const Tile(2), size: 28),
                ],
              ),
            ),
          ...body,
        ],
      ),
    );
  }

  static String _hms(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    return '${h.toString().padLeft(2, '0')}:'
        '${m.toString().padLeft(2, '0')}:'
        '${s.toString().padLeft(2, '0')}';
  }
}
