import 'dart:async';

import 'package:flutter/material.dart';

import '../data/game_backend.dart';
import '../models/question.dart';
import '../state/auth_service.dart';
import '../state/game_controller.dart';
import '../state/player_store.dart';
import '../theme/app_theme.dart';
import '../widgets/confetti.dart';
import '../widgets/emoji.dart';
import '../widgets/ui.dart';
import 'game_screen.dart';
import 'profile_screen.dart';
import 'ranking_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.questions});

  final List<Question> questions;

  static const _levels = [
    (
      number: 1,
      emoji: '🌱',
      name: 'Fundamentos',
      description: 'O que é a TC, raios X, cortes, reconstrução 3D e a escala Hounsfield.',
      tone: Tone.mint,
    ),
    (
      number: 2,
      emoji: '🔎',
      name: 'Densidades e janelas',
      description: 'Hipo e hiperatenuação, janelas de visualização e planos de imagem.',
      tone: Tone.stone,
    ),
    (
      number: 3,
      emoji: '🩺',
      name: 'Aplicações clínicas',
      description: 'Metástases, obesidade e L4, angiotomografia, tumores nasais e hérnia de disco.',
      tone: Tone.brand,
    ),
    (
      number: 4,
      emoji: '⚙️',
      name: 'Técnica e artefatos',
      description: 'Movimento, volume parcial, ALARA, anestesia e contraste.',
      tone: Tone.amber,
    ),
    (
      number: 5,
      emoji: '🧠',
      name: 'Interpretação e prática',
      description: 'Situações da rotina: encéfalo, metástases, tumores nasais, perícia e planejamento cirúrgico.',
      tone: Tone.coral,
    ),
    (
      number: PlayerStore.finalStage,
      emoji: '🩻',
      name: 'Casos clínicos',
      description: 'A fase final: 10 casos clínicos completos, com 5 alternativas. Abre depois dos 5 níveis.',
      tone: Tone.brand,
    ),
  ];

  /// "Jogar agora": as 10 questões de teste, que não valem pontos.
  void _playTest(BuildContext context) => _open(context, GameMode.classic, [
    for (final q in questions)
      if (q.set == QuestionSet.teste) q,
  ], practice: true);

  /// Partida valendo pontos: um nível (1 a 5) ou, sem nível, todas as questões.
  void _playScoring(BuildContext context, GameMode mode, [int? level]) => _open(context, mode, _scoring(level));

  void _open(BuildContext context, GameMode mode, List<Question> list, {bool practice = false}) => Navigator.of(context)
      .push(
        MaterialPageRoute<void>(
          builder: (_) => GameScreen(mode: mode, questions: list, practice: practice),
        ),
      );

  List<Question> _scoring([int? level]) => [
    for (final q in questions)
      if (q.set == QuestionSet.valendo && (level == null || q.level == level)) q,
  ];

  @override
  Widget build(BuildContext context) {
    final store = PlayerScope.of(context);
    final wide = context.screenWidth >= 980;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: 48),
        children: [
          FloatingNav(
            leading: const BrandMark(),
            trailing: [
              if (!context.isPhone)
                StatPill(
                  emoji: '🔥',
                  value: '${store.activeStreak}',
                  tone: Tone.clay,
                  tooltip: 'Ofensiva: dias seguidos jogando',
                ),
              StatPill(emoji: '💎', value: '${store.coins}', tooltip: 'Moedas'),
              if (!context.isPhone) _LevelChip(level: store.level),
              RoundIconButton(
                icon: Icons.emoji_events_outlined,
                tooltip: 'Ranking',
                onPressed: () =>
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const RankingScreen())),
              ),
              const _AccountButton(),
            ],
          ),
          SizedBox(height: context.isPhone ? 28 : 56),
          ResponsiveBody(
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(flex: 6, child: _Hero(onPlay: () => _playTest(context))),
                      const SizedBox(width: 48),
                      const Expanded(flex: 4, child: _PlayerCard()),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Hero(onPlay: () => _playTest(context)),
                      const SizedBox(height: 28),
                      const _PlayerCard(),
                    ],
                  ),
          ),
          SizedBox(height: context.isPhone ? 48 : 80),
          ResponsiveBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Eyebrow('Valendo pontos'),
                const SizedBox(height: 10),
                Headline('Escolha seu [brand:nível]', size: context.isPhone ? 30 : 40),
                const SizedBox(height: 8),
                const Text(
                  'Cada nível vale pontos, XP, moedas e lugar no ranking. Comece pelo 1 e vá subindo.',
                  style: mutedText,
                ),
                const SizedBox(height: 24),
                _Grid(
                  children: [
                    for (final l in _levels)
                      _ModeCard(
                        emoji: l.emoji,
                        title: l.number == PlayerStore.finalStage
                            ? '${l.name} · Fase final'
                            : 'Nível ${l.number} · ${l.name}',
                        description: l.description,
                        tags: [
                          '${_scoring(l.number).length} questões',
                          if (store.passedStages.contains(l.number)) 'Concluído' else 'Vale pontos',
                        ],
                        tone: l.tone,
                        lockedHint: store.isStageUnlocked(l.number)
                            ? null
                            : l.number == PlayerStore.finalStage
                            ? 'Passe nos 5 níveis para abrir'
                            : 'Passe no nível ${l.number - 1} para abrir',
                        onTap: () => _playScoring(context, GameMode.classic, l.number),
                      ),
                    _ModeCard(
                      emoji: '♾️',
                      title: 'Sobrevivência',
                      description:
                          'As ${_scoring().length} questões de todos os níveis, sem fim. O tempo diminui a cada 5 respostas.',
                      tags: ['Até errar 3', 'Recorde: ${store.bestSurvival}'],
                      tone: Tone.clay,
                      lockedHint: store.survivalUnlocked ? null : 'Passe no nível 5 para abrir',
                      onTap: () => _playScoring(context, GameMode.survival),
                    ),
                  ],
                ),
                SizedBox(height: context.isPhone ? 48 : 72),
                const Eyebrow('Recompensas'),
                const SizedBox(height: 10),
                Headline('Volte todo dia, ganhe [amber:mais]', size: context.isPhone ? 30 : 40),
                const SizedBox(height: 24),
                const _Grid(children: [_ChestCard(), _StreakCard(), _PowerUpsCard()]),
                SizedBox(height: context.isPhone ? 48 : 72),
                const Eyebrow('Conquistas'),
                const SizedBox(height: 10),
                Headline('Colecione [stone:medalhas]', size: context.isPhone ? 30 : 40),
                const SizedBox(height: 24),
                const _Achievements(),
                const SizedBox(height: 56),
                const Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: 'Feito por '),
                      TextSpan(
                        text: 'Thayssa Vitoria Machado Muniz',
                        style: TextStyle(color: AppColors.brand600, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.inkMuted),
                ),
                const SizedBox(height: 6),
                // Crédito exigido pela licença dos emojis (CC BY-SA 4.0).
                const Text(
                  'Emojis por OpenMoji, o projeto aberto de emojis e ícones (openmoji.org) · '
                  'Licença CC BY-SA 4.0 (creativecommons.org/licenses/by-sa/4.0)',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Foto do jogador (abre o perfil) ou botão de entrar, no modo sem conta.
class _AccountButton extends StatelessWidget {
  const _AccountButton();

  @override
  Widget build(BuildContext context) {
    final store = PlayerScope.of(context);
    final auth = AuthScope.of(context);
    final profile = store.profile;
    if (store.isOnline) {
      return Tooltip(
        message: 'Meu perfil',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen())),
          child: UserAvatar(name: profile?.nome ?? '', url: store.avatarUrl, size: 40),
        ),
      );
    }
    if (!auth.isAvailable) return const SizedBox.shrink();
    if (context.isPhone) {
      return RoundIconButton(
        icon: Icons.login_rounded,
        tooltip: 'Entrar',
        onPressed: () => AuthScope.read(context).leaveGuestMode(),
      );
    }
    return PillButton(
      label: 'Entrar',
      kind: ButtonStyleKind.dark,
      onPressed: () => AuthScope.read(context).leaveGuestMode(),
    );
  }
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({required this.level});

  final int level;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(AppRadius.pill)),
    child: Text(
      'Nível $level',
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13.5),
    ),
  );
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onPlay});

  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Headline('Eu quero dominar [brand:tomografia] jogando, sem [clay:decoreba]'),
      const SizedBox(height: 18),
      Text.rich(
        const TextSpan(
          children: [
            TextSpan(text: 'Perguntas e casos clínicos de TC veterinária com '),
            TextSpan(
              text: 'vidas, combos e recompensas',
              style: TextStyle(color: AppColors.brand600, fontWeight: FontWeight.w500),
            ),
            TextSpan(text: '. Cada acerto vale XP, moedas e sobe você de nível.'),
          ],
        ),
        style: mutedText.copyWith(fontSize: context.isPhone ? 16 : 18),
      ),
      const SizedBox(height: 26),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          PillButton(label: 'Jogar agora', icon: Icons.arrow_forward_rounded, big: true, onPressed: onPlay),
          PillButton(
            label: 'Como funciona',
            kind: ButtonStyleKind.outline,
            big: true,
            onPressed: () => _showHowToPlay(context),
          ),
        ],
      ),
      const SizedBox(height: 12),
      const Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: 'Partida de teste. ',
              style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink),
            ),
            TextSpan(text: 'Não conta pontos: para valer, escolha um nível abaixo.'),
          ],
        ),
        style: TextStyle(fontSize: 13.5, color: AppColors.inkMuted),
      ),
    ],
  );
}

class _PlayerCard extends StatelessWidget {
  const _PlayerCard();

  @override
  Widget build(BuildContext context) {
    final store = PlayerScope.of(context);
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.brand200, AppColors.brand100],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xxl + 6),
      ),
      child: SoftCard(
        radius: AppRadius.xxl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _LevelRing(level: store.level, progress: store.levelProgress),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.title,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, letterSpacing: -0.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Faltam ${store.xpToNextLevel} XP para o nível ${store.level + 1}',
                        style: const TextStyle(fontSize: 13.5, color: AppColors.inkMuted, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            RoundedProgress(value: store.levelProgress, height: 12),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _MiniStat(label: 'Melhor pontuação', value: '${store.bestClassicScore}'),
                ),
                Expanded(
                  child: _MiniStat(label: 'Recorde sobrevivência', value: '${store.bestSurvival}'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MiniStat(label: 'Precisão', value: '${(store.accuracy * 100).round()}%'),
                ),
                Expanded(
                  child: _MiniStat(label: 'Maior combo', value: 'x${store.bestCombo}'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelRing extends StatelessWidget {
  const _LevelRing({required this.level, required this.progress});

  final int level;
  final double progress;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 74,
    child: Stack(
      fit: StackFit.expand,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(end: progress),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => CircularProgressIndicator(
            value: v,
            strokeWidth: 7,
            strokeCap: StrokeCap.round,
            color: AppColors.brand500,
            backgroundColor: AppColors.brand100,
          ),
        ),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'NÍVEL',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                  color: AppColors.inkMuted,
                ),
              ),
              Text('$level', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, height: 1.1)),
            ],
          ),
        ),
      ],
    ),
  );
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label, value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted, fontWeight: FontWeight.w500),
      ),
      Text(
        value,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()]),
      ),
    ],
  );
}

/// Grade responsiva de cartões (1 a 3 colunas) com alturas iguais por linha.
class _Grid extends StatelessWidget {
  const _Grid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      const gap = 16.0;
      final cols = c.maxWidth >= 900 ? 3 : (c.maxWidth >= 600 ? 2 : 1);
      return Column(
        children: [
          for (var i = 0; i < children.length; i += cols)
            Padding(
              padding: EdgeInsets.only(bottom: i + cols < children.length ? gap : 0),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var j = 0; j < cols; j++) ...[
                      if (j > 0) const SizedBox(width: gap),
                      Expanded(child: i + j < children.length ? children[i + j] : const SizedBox()),
                    ],
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _EmojiTile extends StatelessWidget {
  const _EmojiTile({required this.emoji, required this.tone});

  static const size = 56.0;

  final String emoji;
  final Tone tone;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: tone.background, borderRadius: BorderRadius.circular(size * 0.32)),
    child: Emoji(emoji, size: size * 0.58),
  );
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.emoji,
    required this.title,
    required this.description,
    required this.tags,
    required this.tone,
    required this.onTap,
    this.lockedHint,
  });

  final String emoji, title, description;
  final List<String> tags;
  final Tone tone;
  final VoidCallback onTap;

  /// Quando não é nulo, o cartão está trancado e mostra como liberar.
  final String? lockedHint;

  @override
  Widget build(BuildContext context) {
    final locked = lockedHint != null;
    final card = SoftCard(
      onTap: locked
          ? () => ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text('$lockedHint.')))
          : onTap,
      radius: AppRadius.xxl,
      child: _content(locked),
    );
    return locked ? Opacity(opacity: 0.6, child: card) : card;
  }

  Widget _content(bool locked) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          _EmojiTile(emoji: emoji, tone: locked ? Tone.stone : tone),
          const Spacer(),
          Icon(locked ? Icons.lock_outline_rounded : Icons.arrow_forward_rounded, color: AppColors.ink),
        ],
      ),
      const SizedBox(height: 18),
      Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, letterSpacing: -0.5)),
      const SizedBox(height: 6),
      Text(description, style: mutedText.copyWith(fontSize: 14.5)),
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final t in tags)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: tone.background, borderRadius: BorderRadius.circular(AppRadius.pill)),
              child: Text(
                t,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: tone.foreground),
              ),
            ),
        ],
      ),
    ],
  );
}

class _ChestCard extends StatelessWidget {
  const _ChestCard();

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final int won;
    try {
      won = await PlayerScope.read(context).openChest();
    } on BackendFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
    if (!context.mounted || won == 0) return;
    await showDialog<void>(
      context: context,
      builder: (context) => Stack(
        children: [
          AlertDialog(
            title: const Center(child: Emoji('🎁', size: 72)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Headline('Baú [amber:aberto]!', size: 28, textAlign: TextAlign.center),
                const SizedBox(height: 10),
                EmojiText(
                  'Você ganhou $won 💎. Volte amanhã para abrir outro.',
                  textAlign: TextAlign.center,
                  style: mutedText,
                ),
              ],
            ),
            actions: [
              Center(
                child: PillButton(label: 'Pegar moedas', onPressed: () => Navigator.pop(context)),
              ),
            ],
          ),
          const Positioned.fill(child: Confetti(pieces: 90)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final available = PlayerScope.of(context).chestAvailable;
    return SoftCard(
      radius: AppRadius.xxl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _EmojiTile(emoji: '🎁', tone: Tone.amber),
          const SizedBox(height: 18),
          const Text('Baú diário', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          EmojiText(
            available ? 'Tem ${PlayerStore.chestCoins} 💎 esperando por você hoje.' : 'Já abriu hoje. Volte amanhã!',
            style: mutedText.copyWith(fontSize: 14.5),
          ),
          const Spacer(),
          const SizedBox(height: 16),
          PillButton(
            label: available ? 'Abrir baú' : 'Volte amanhã',
            kind: ButtonStyleKind.dark,
            onPressed: available ? () => unawaited(_open(context)) : null,
          ),
        ],
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard();

  @override
  Widget build(BuildContext context) {
    final store = PlayerScope.of(context);
    final streak = store.activeStreak;
    return SoftCard(
      radius: AppRadius.xxl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _EmojiTile(emoji: '🔥', tone: Tone.clay),
          const SizedBox(height: 18),
          Text(
            streak == 0 ? 'Comece uma ofensiva' : '$streak ${streak == 1 ? 'dia' : 'dias'} de ofensiva',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            store.playedToday
                ? 'Você já jogou hoje. Amanhã tem mais!'
                : 'Jogue uma partida hoje para ${streak == 0 ? 'começar' : 'não perder'} a sequência.',
            style: mutedText.copyWith(fontSize: 14.5),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Container(
                    height: 8,
                    margin: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                      color: i < (streak % 7 == 0 && streak > 0 ? 7 : streak % 7) ? AppColors.clayInk : AppColors.clay,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PowerUpsCard extends StatelessWidget {
  const _PowerUpsCard();

  @override
  Widget build(BuildContext context) => SoftCard(
    radius: AppRadius.xxl,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _EmojiTile(emoji: '⚡', tone: Tone.stone),
        const SizedBox(height: 18),
        const Text('Ajudas', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text('Use suas moedas durante a partida.', style: mutedText.copyWith(fontSize: 14.5)),
        const SizedBox(height: 14),
        for (final p in PowerUp.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Emoji(p.emoji, size: 21),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(switch (p) {
                    PowerUp.fiftyFifty => '50/50: elimina 2 erradas',
                    PowerUp.extraTime => '+15 segundos no relógio',
                    PowerUp.skip => 'Pular sem perder vida',
                  }, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                ),
                EmojiText(
                  '💎${p.cost}',
                  style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.brand700),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class _Achievement {
  const _Achievement(this.emoji, this.name, this.description, this.unlocked);

  final String emoji, name, description;
  final bool unlocked;
}

class _Achievements extends StatelessWidget {
  const _Achievements();

  @override
  Widget build(BuildContext context) {
    final s = PlayerScope.of(context);
    final list = [
      _Achievement('🎯', 'Primeiro acerto', 'Acerte sua primeira questão', s.totalCorrect >= 1),
      _Achievement('🔥', 'Em chamas', 'Faça um combo de 5', s.bestCombo >= 5),
      _Achievement('⭐', 'Perfeccionista', 'Ganhe 3 estrelas numa partida de 10', s.bestClassicStars >= 3),
      _Achievement('♾️', 'Sobrevivente', 'Acerte 15 no modo Sobrevivência', s.bestSurvival >= 15),
      _Achievement('📅', 'Disciplina', 'Ofensiva de 7 dias', s.streakDays >= 7),
      _Achievement('🚀', 'Residente', 'Chegue ao nível 4', s.level >= 4),
      _Achievement('🧠', 'Centena', 'Responda 100 questões', s.totalAnswered >= 100),
      _Achievement('👑', 'Mestre da TC', 'Chegue ao nível 7', s.level >= 7),
    ];
    final unlocked = list.where((a) => a.unlocked).length;
    return SoftCard(
      radius: AppRadius.xxl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$unlocked de ${list.length} desbloqueadas',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: context.isPhone ? 80 : 140,
                child: RoundedProgress(value: unlocked / list.length),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final a in list)
                Tooltip(
                  message: a.description,
                  child: Container(
                    width: 150,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: a.unlocked ? AppColors.brand50 : AppColors.paper,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(color: a.unlocked ? AppColors.brand300 : AppColors.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Opacity(opacity: a.unlocked ? 1 : 0.3, child: Emoji(a.emoji, size: 32)),
                        const SizedBox(height: 8),
                        Text(
                          a.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: a.unlocked ? AppColors.ink : AppColors.inkMuted,
                          ),
                        ),
                        Text(
                          a.description,
                          style: const TextStyle(fontSize: 12, color: AppColors.inkMuted, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

void _showHowToPlay(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  constraints: const BoxConstraints(maxWidth: 640),
  builder: (context) => SafeArea(
    child: ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      children: const [
        Headline('Como [brand:funciona]', size: 30),
        SizedBox(height: 18),
        _Rule('❤️', 'Você tem 3 vidas. Errar ou deixar o tempo acabar custa uma.'),
        _Rule('🔥', 'Acertos seguidos viram combo: x1,5 com 3, x2 com 5 e x3 com 8.'),
        _Rule('⏱️', 'Cada questão tem até 5 minutos. Quanto mais rápido você responde, mais pontos ganha.'),
        _Rule('💎', 'Cada acerto dá moedas para usar nas ajudas: 50/50, +15s e pular.'),
        _Rule('⭐', 'Nas partidas de 10 questões, 5 acertos = 1 estrela, 7 = 2 e 9 = 3.'),
        _Rule('✨', 'Ganhe XP para subir de nível e desbloquear conquistas.'),
        _Rule('🎁', 'Abra o baú todo dia e mantenha sua ofensiva.'),
      ],
    ),
  ),
);

class _Rule extends StatelessWidget {
  const _Rule(this.emoji, this.text);

  final String emoji, text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Emoji(emoji, size: 25),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 15.5, height: 1.5, fontWeight: FontWeight.w500)),
        ),
      ],
    ),
  );
}
