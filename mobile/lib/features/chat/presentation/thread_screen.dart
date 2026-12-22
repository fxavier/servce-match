import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_paths.dart';
import '../../../core/locale/market_locale.dart';
import '../../../core/network/app_exception.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../core/network/problem_mapping.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/errors/problem_message.dart';
import '../../../shared/pagination/paginated_controller.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/skeleton_list.dart';
import 'chat_providers.dart';
import 'thread_controller.dart';
import 'visible_polling.dart';

/// Largura máxima de um balão, em fração do ecrã.
const double _bubbleMaxWidthFactor = 0.8;

/// Uma conversa: mensagens da mais recente (em baixo) para a mais antiga,
/// polling com `mergeFirstPage` enquanto está à vista e compositor fixo em
/// baixo. [counterpartName]/[requestTitle] só existem quando se chega pela
/// lista (o contrato não tem `GET /v1/conversations/{id}`).
class ThreadScreen extends ConsumerStatefulWidget {
  const ThreadScreen({
    required this.conversationId,
    this.counterpartName,
    this.requestTitle,
    super.key,
  });

  final String conversationId;
  final String? counterpartName;
  final String? requestTitle;

  @override
  ConsumerState<ThreadScreen> createState() => _ThreadScreenState();
}

class _ThreadScreenState extends ConsumerState<ThreadScreen> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send(ThreadController thread) {
    final body = _text.text.trim();
    if (body.isEmpty) return;
    thread.send(body);
    _text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final thread = ref.watch(threadProvider(widget.conversationId));

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.counterpartName ?? l10n.chat_threadTitleFallback,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: VisiblePolling(
        interval: ref.watch(threadPollIntervalProvider),
        onTick: thread.poll,
        child: Column(
          children: [
            const OfflineBanner(),
            if (widget.requestTitle != null)
              _RequestStrip(title: widget.requestTitle!),
            Expanded(
              child: _MessageList(
                thread: thread,
                counterpartName: widget.counterpartName,
              ),
            ),
            _Composer(controller: _text, onSend: () => _send(thread)),
          ],
        ),
      ),
    );
  }
}

/// Título do pedido por baixo da barra: quebra linha em vez de cortar com
/// texto grande (a barra tem altura fixa).
class _RequestStrip extends StatelessWidget {
  const _RequestStrip({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: double.infinity,
      color: colors.surface,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Text(
        title,
        style: Theme.of(context).textTheme.bodySmall,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _MessageList extends ConsumerWidget {
  const _MessageList({required this.thread, required this.counterpartName});

  final ThreadController thread;
  final String? counterpartName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final me = ref.watch(chatKnownSenderIdProvider);
    final messages = thread.messages;
    final pending = thread.pending;
    final accepted = thread.accepted;
    final hasLocal = pending.isNotEmpty || accepted.isNotEmpty;

    const padding = EdgeInsets.all(AppSpacing.lg);

    if (messages.status == PaginatedStatus.error && !hasLocal) {
      return ListView(
        padding: padding,
        children: [ErrorState(error: messages.error!, onRetry: messages.load)],
      );
    }
    if (messages.status == PaginatedStatus.loading && !hasLocal) {
      return ListView(padding: padding, children: const [SkeletonList()]);
    }
    if (messages.items.isEmpty && !hasLocal) {
      return ListView(
        padding: padding,
        children: [
          EmptyState(
            title: l10n.chat_threadEmptyTitle,
            description: l10n.chat_threadEmptyMessage,
            icon: Icons.chat_bubble_outline,
          ),
        ],
      );
    }

    final entries = <Object>[...pending, ...accepted, ...messages.items];
    // Primeira carga falhou mas há mensagens locais: mantém erro + retry no
    // topo da lista em vez de esconder o histórico em falta.
    final loadFailed = messages.status == PaginatedStatus.error;
    final footer = loadFailed || messages.hasMore ? 1 : 0;
    return ListView.separated(
      // Lista invertida: o índice 0 (a mais recente) fica colado ao
      // compositor e as mais antigas carregam-se ao subir.
      reverse: true,
      padding: padding,
      itemCount: entries.length + footer,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, i) {
        if (i == entries.length) {
          if (loadFailed) {
            return ErrorState(error: messages.error!, onRetry: messages.load);
          }
          return _OlderFooter(
            key: ValueKey((i, messages.nextCursor)),
            failed: messages.loadMoreFailed,
            onShown: messages.loadMore,
          );
        }
        return switch (entries[i]) {
          PendingMessage p => _PendingBubble(
            pending: p,
            onRetry: () => thread.retry(p.localId),
          ),
          Message m => _MessageBubble(
            message: m,
            // null = ainda não sei quem sou: renderização neutra.
            mine: me == null ? null : m.senderId == me,
            counterpartName: counterpartName,
          ),
          _ => const SizedBox.shrink(),
        };
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.body, required this.mine, this.muted = false});

  final String body;
  final bool mine;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width * _bubbleMaxWidthFactor;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: mine ? colors.accent : colors.surface2,
          borderRadius: AppRadii.lgAll,
        ),
        child: Opacity(
          opacity: muted ? 0.7 : 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Text(
              body,
              style: text.bodyMedium?.copyWith(
                color: mine ? colors.onAccent : colors.foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.mine,
    required this.counterpartName,
  });

  final Message message;
  final bool? mine;
  final String? counterpartName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final time = formatDateTime(message.sentAt);
    // Regra enquanto `mine == null` (ver `chatKnownSenderIdProvider`): todas
    // as mensagens à esquerda, sem cor de "minha", sem estado Enviada/Lida e
    // sem nome do remetente; nenhum dos lados é afirmado.
    final known = mine != null;
    final isMine = mine ?? false;
    final status =
        isMine
            ? ' · ${message.readAt != null ? l10n.chat_statusRead : l10n.chat_statusSent}'
            : '';
    return Semantics(
      container: true,
      excludeSemantics: true,
      label:
          !known
              ? l10n.chat_messageSemanticsNeutral(time, message.body)
              : l10n.chat_messageSemantics(
                isMine
                    ? l10n.chat_mine
                    : counterpartName ?? l10n.chat_otherParty,
                time,
                message.body,
              ),
      child: Column(
        crossAxisAlignment:
            isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          _Bubble(body: message.body, mine: isMine),
          const SizedBox(height: AppSpacing.xs),
          Text('$time$status', style: text.bodySmall),
        ],
      ),
    );
  }
}

class _PendingBubble extends StatelessWidget {
  const _PendingBubble({required this.pending, required this.onRetry});

  final PendingMessage pending;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final failed = pending.state == PendingState.failed;
    final subscriptionRequired =
        failed &&
        mapProblem(
          pending.error ?? const OfflineException(),
        ).isSubscriptionRequired;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Semantics(
          container: true,
          excludeSemantics: true,
          label: l10n.chat_pendingSemantics(
            l10n.chat_mine,
            failed ? l10n.chat_statusFailed : l10n.chat_statusSending,
            pending.body,
          ),
          child: _Bubble(body: pending.body, mine: true, muted: !failed),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (failed) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              '${l10n.chat_statusFailed} · ${problemMessage(l10n, mapProblem(pending.error ?? const OfflineException()))}',
              style: text.bodySmall?.copyWith(color: colors.errorText),
              textAlign: TextAlign.end,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (subscriptionRequired) ...[
            AppButton(
              key: const Key('chat_subscribe'),
              label: l10n.chat_subscribeCta,
              icon: Icons.workspace_premium_outlined,
              onPressed: () => context.push(subscriptionPath),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          AppButton(
            key: Key('chat_retry_${pending.localId}'),
            label: l10n.chat_retrySend,
            icon: Icons.refresh_rounded,
            variant: AppButtonVariant.outline,
            onPressed: onRetry,
          ),
        ] else
          ExcludeSemantics(
            child: Text(l10n.chat_statusSending, style: text.bodySmall),
          ),
      ],
    );
  }
}

class _OlderFooter extends StatefulWidget {
  const _OlderFooter({required this.onShown, required this.failed, super.key});

  final VoidCallback onShown;
  final bool failed;

  @override
  State<_OlderFooter> createState() => _OlderFooterState();
}

class _OlderFooterState extends State<_OlderFooter> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.failed) widget.onShown();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (widget.failed) {
      return Center(
        child: AppButton(
          key: const Key('chat_older_retry'),
          label: l10n.chat_olderRetry,
          variant: AppButtonVariant.outline,
          onPressed: widget.onShown,
        ),
      );
    }
    return Semantics(
      label: l10n.chat_olderLoading,
      child: const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.md),
          child: SizedBox.square(
            dimension: AppSizes.spinner,
            child: CircularProgressIndicator(),
          ),
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({required this.controller, required this.onSend});

  final TextEditingController controller;
  final VoidCallback onSend;

  /// Limite do contrato (`CreateMessage.body.maxLength`).
  static const _maxLength = 4000;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    return Material(
      color: colors.surface,
      shape: Border(top: BorderSide(color: colors.line)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Semantics(
                  label: l10n.chat_composerLabel,
                  child: TextField(
                    key: const Key('chat_composer'),
                    controller: controller,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: _maxLength,
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: l10n.chat_composerHint,
                      counterText: '',
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder:
                    (context, value, _) => IconButton.filled(
                      key: const Key('chat_send'),
                      tooltip: l10n.chat_send,
                      onPressed: value.text.trim().isEmpty ? null : onSend,
                      style: IconButton.styleFrom(
                        minimumSize: const Size.square(AppSizes.touchTarget),
                        backgroundColor: colors.accent,
                        foregroundColor: colors.onAccent,
                        disabledBackgroundColor: colors.surface2,
                        disabledForegroundColor: colors.muted,
                      ),
                      icon: const Icon(Icons.send_rounded),
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
