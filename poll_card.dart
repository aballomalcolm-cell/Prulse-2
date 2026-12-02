import 'package:flutter/material.dart';

import '../models.dart';
import '../strings.dart';
import '../theme.dart';
import 'format.dart';
import 'retro.dart';

/// Une carte « Vote du quartier » : on touche un choix, puis on voit les résultats.
class PollCard extends StatelessWidget {
  const PollCard({
    required this.poll,
    required this.now,
    required this.counts,
    required this.myVote,
    required this.mine,
    required this.onVote,
    this.statusLabel,
  });

  final Post poll;
  final int now;
  final List<int> counts;
  final int? myVote;
  final bool mine;
  final void Function(int option) onVote;
  final String? statusLabel;

  @override
  Widget build(BuildContext context) {
    final L l = L.of(context);
    final Poll? data = Poll.parse(poll.text);
    if (data == null) {
      return const SizedBox.shrink();
    }
    final int total = counts.fold<int>(0, (int a, int b) => a + b);
    final bool canVote = myVote == null;
    final bool showResults = !canVote || mine;
    return RetroBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              RetroTag(label: l.t('wa.poll.tag'), color: PColors.sun),
              const Spacer(),
              Text(
                '${poll.author} · ${agoText(l, poll.createdAt, now)}',
                style: TextStyle(fontSize: 12, color: PColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            data.question,
            style: const TextStyle(
              fontSize: 17,
              height: 1.3,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < data.options.length; i++) ...<Widget>[
            _option(data.options[i], i, total),
            const SizedBox(height: 8),
          ],
          Text(
            canVote
                ? l.t('wa.poll.tap')
                : '${l.t('wa.poll.done')} · '
                    '${l.f('wa.poll.votes', <String, String>{'n': '$total'})}',
            style: TextStyle(fontSize: 12, color: PColors.muted),
          ),
          if (showResults && canVote)
            Text(
              l.f('wa.poll.votes', <String, String>{'n': '$total'}),
              style: TextStyle(fontSize: 12, color: PColors.muted),
            ),
          const SizedBox(height: 2),
          Text(
            l.t('wa.poll.note'),
            style: TextStyle(fontSize: 11, color: PColors.muted),
          ),
          if (poll.hops > 0 && !mine)
            Text(
              l.f('wa.poll.hops', <String, String>{'n': '${poll.hops}'}),
              style: TextStyle(fontSize: 11, color: PColors.muted),
            ),
          if (statusLabel != null)
            Text(
              statusLabel!,
              style: TextStyle(fontSize: 11, color: PColors.muted),
            ),
        ],
      ),
    );
  }

  Widget _option(String label, int index, int total) {
    final bool canVote = myVote == null;
    final bool showResults = !canVote || mine;
    final bool chosen = myVote == index;
    final int count = index < counts.length ? counts[index] : 0;
    final double share = total == 0 ? 0 : count / total;
    final Widget row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              chosen ? '✓ $label' : label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: chosen ? FontWeight.w900 : FontWeight.w600,
              ),
            ),
          ),
          if (showResults)
            Text(
              '${(share * 100).round()} %  ($count)',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
        ],
      ),
    );
    final Widget body = DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: PColors.ink, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          height: 44,
          child: Stack(
            children: <Widget>[
              if (showResults)
                Positioned.fill(
                  child: LinearProgressIndicator(
                    value: share,
                    backgroundColor: PColors.card,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      chosen ? PColors.sun : PColors.leaf,
                    ),
                  ),
                ),
              Positioned.fill(child: Align(alignment: Alignment.centerLeft, child: row)),
            ],
          ),
        ),
      ),
    );
    if (!canVote) {
      return body;
    }
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => onVote(index),
      child: body,
    );
  }
}
