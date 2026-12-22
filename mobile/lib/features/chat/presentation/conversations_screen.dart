import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_paths.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/pagination/paginated_controller.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/paginated_list_view.dart';
import '../../../shared/widgets/status_badge.dart';
import '../domain/chat_time.dart';
import 'chat_providers.dart';
import 'visible_polling.dart';

/// Separador "Conversas": uma linha por conversa com o nome da contraparte,
/// o título do pedido, a pré-visualização, a hora (Maputo) e as mensagens por
/// ler tal como o servidor as conta. Reordenada por atividade pelo servidor,
/// por isso o polling faz `refresh()`.
class ConversationsScreen extends ConsumerWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.watch(conversationsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.chat_listTitle)),
      body: VisiblePolling(
        interval: ref.watch(conversationsPollIntervalProvider),
        onTick: () async {
          // Com a primeira carga em erro não recarrega a cada tick.
          if (controller.status == PaginatedStatus.error) return;
          await controller.refresh();
        },
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: PaginatedListView<ConversationSummary>(
                controller: controller,
                itemBuilder:
                    (context, conversation, _) => ConversationTile(
                      conversation: conversation,
                      onTap: () async {
                        await context.push(
                          conversationPath(conversation.id),
                          extra: conversation,
                        );
                        // Voltar da conversa: as não lidas mudaram.
                        if (context.mounted) await controller.refresh();
                      },
                    ),
                empty: EmptyState(
                  title: l10n.chat_listEmptyTitle,
                  description: l10n.chat_listEmptyMessage,
                  icon: Icons.chat_bubble_outline,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Uma linha da lista de conversas.
class ConversationTile extends StatelessWidget {
  const ConversationTile({
    required this.conversation,
    required this.onTap,
    super.key,
  });

  final ConversationSummary conversation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final unread = conversation.unreadCount;
    final lastAt = conversation.lastMessageAt;
    final preview = conversation.lastMessagePreview;
    final nameStyle = text.titleMedium?.copyWith(
      fontWeight: unread > 0 ? FontWeight.w800 : null,
    );

    return Semantics(
      container: true,
      label: l10n.chat_conversationSemantics(
        conversation.counterpartName,
        conversation.requestTitle,
      ),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ChatAvatar(
                name: conversation.counterpartName,
                seed: conversation.counterpartAvatarSeed,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Wrap: com texto grande a hora (e as não lidas) desce
                    // para a linha seguinte em vez de espremer o nome.
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          Text(
                            conversation.counterpartName,
                            style: nameStyle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (lastAt != null)
                                Text(
                                  formatChatTime(lastAt),
                                  style: text.bodySmall,
                                ),
                              if (unread > 0) ...[
                                const SizedBox(width: AppSpacing.sm),
                                Semantics(
                                  label: l10n.chat_unreadBadge(unread),
                                  excludeSemantics: true,
                                  child: StatusBadge(
                                    label: '$unread',
                                    tone: AppTone.accent,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    Text(
                      conversation.requestTitle,
                      style: text.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      preview ?? l10n.chat_listNoMessages,
                      style: text.bodyMedium?.copyWith(
                        color: unread > 0 ? null : colors.muted,
                        fontStyle: preview == null ? FontStyle.italic : null,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Avatar genérico: iniciais sobre um tom derivado da semente (nunca uma
/// foto real — o contrato só dá uma semente).
class ChatAvatar extends StatelessWidget {
  const ChatAvatar({required this.name, required this.seed, super.key});

  final String name;
  final String seed;

  static const _tones = [
    AppTone.accent,
    AppTone.signal,
    AppTone.success,
    AppTone.neutral,
  ];

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tone =
        _tones[seed.codeUnits.fold<int>(0, (a, b) => a + b) % _tones.length];
    return ExcludeSemantics(
      child: Container(
        width: AppSizes.touchTarget,
        height: AppSizes.touchTarget,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.toneBackground(tone),
          border: Border.all(color: colors.toneBorder(tone)),
        ),
        child: Text(
          initialsOf(name),
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(color: colors.toneText(tone)),
          textScaler: TextScaler.noScaling,
        ),
      ),
    );
  }
}
