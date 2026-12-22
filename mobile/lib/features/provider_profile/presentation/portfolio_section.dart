import 'package:flutter/material.dart';

import '../../../core/network/problem_mapping.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/errors/problem_message.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/inline_notice.dart';
import '../domain/editor_state.dart';

const _columns = 3;

/// Portefólio: fotos existentes (só URL) e novas (envio por URL
/// pré-assinado), com estado de envio, retry e remoção.
class PortfolioSection extends StatelessWidget {
  const PortfolioSection({
    required this.state,
    required this.onAdd,
    required this.onRetry,
    required this.onRemove,
    this.enabled = true,
    super.key,
  });

  /// `false` durante o envio do perfil: nada se edita a meio de um `PUT`.
  final bool enabled;
  final EditorState state;
  final VoidCallback onAdd;
  final ValueChanged<String> onRetry;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final failed = state.photos.where((p) => p.status == PhotoStatus.failed);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.provider_profile_portfolio_title,
            style: text.titleMedium,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (state.photos.isEmpty)
          Text(
            l10n.provider_profile_portfolio_empty,
            style: text.bodyMedium?.copyWith(color: colors.muted),
          )
        else
          LayoutBuilder(
            builder: (context, box) {
              final tile =
                  (box.maxWidth - AppSpacing.sm * (_columns - 1)) / _columns;
              return Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final photo in state.photos)
                    SizedBox.square(
                      dimension: tile,
                      child: _PhotoTile(
                        key: Key('photoTile_${photo.localId}'),
                        enabled: enabled,
                        photo: photo,
                        onRetry: () => onRetry(photo.localId),
                        onRemove: () => onRemove(photo.localId),
                      ),
                    ),
                ],
              );
            },
          ),
        if (failed.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          InlineNotice(
            key: const Key('photoUploadError'),
            message:
                failed.first.error == null
                    ? l10n.provider_profile_portfolio_failed
                    : problemMessage(l10n, mapProblem(failed.first.error!)),
          ),
        ],
        if (state.pickFailed) ...[
          const SizedBox(height: AppSpacing.md),
          InlineNotice(message: l10n.provider_profile_portfolio_pick_failed),
        ],
        if (state.unsupportedPhoto) ...[
          const SizedBox(height: AppSpacing.md),
          InlineNotice(
            key: const Key('photoUnsupported'),
            message: l10n.provider_profile_portfolio_unsupported_type,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            key: const Key('profileAddPhoto'),
            label: l10n.provider_profile_portfolio_add,
            icon: Icons.add_photo_alternate_outlined,
            variant: AppButtonVariant.outline,
            onPressed: enabled ? onAdd : null,
          ),
        ),
      ],
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.photo,
    required this.onRetry,
    required this.onRemove,
    required this.enabled,
    super.key,
  });

  final bool enabled;
  final PortfolioPhoto photo;
  final VoidCallback onRetry;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);

    Widget placeholder() => ColoredBox(
      color: colors.surface2,
      child: Icon(Icons.image_outlined, color: colors.muted),
    );

    final Widget image =
        photo.bytes != null
            ? Image.memory(
              photo.bytes!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder(),
            )
            : photo.url != null
            ? Image.network(
              photo.url!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder(),
            )
            : placeholder();

    return ClipRRect(
      borderRadius: AppRadii.mdAll,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            image: true,
            label: l10n.provider_profile_portfolio_photo,
            child: image,
          ),
          if (photo.status == PhotoStatus.uploading)
            Semantics(
              label: l10n.provider_profile_portfolio_uploading,
              child: const ColoredBox(
                color: AppPalette.scrim,
                child: Center(
                  child: CircularProgressIndicator(color: AppPalette.white),
                ),
              ),
            ),
          if (photo.status == PhotoStatus.failed)
            Semantics(
              button: true,
              label: l10n.provider_profile_portfolio_retry,
              child: InkWell(
                key: const Key('photoRetry'),
                onTap: enabled ? onRetry : null,
                child: const ColoredBox(
                  color: AppPalette.scrim,
                  child: Center(
                    child: Icon(Icons.refresh_rounded, color: AppPalette.white),
                  ),
                ),
              ),
            ),
          Align(
            alignment: AlignmentDirectional.topEnd,
            child: IconButton(
              key: const Key('photoRemove'),
              tooltip: l10n.provider_profile_portfolio_remove,
              onPressed: enabled ? onRemove : null,
              icon: const Icon(Icons.close_rounded),
              style: IconButton.styleFrom(
                backgroundColor: AppPalette.scrim,
                foregroundColor: AppPalette.white,
                minimumSize: const Size.square(AppSizes.touchTarget),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
