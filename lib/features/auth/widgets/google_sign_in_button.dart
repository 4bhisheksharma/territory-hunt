import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:territory_hunt/core/constants/app_assets.dart';

/// Branded "Continue with Google" button using the Google logo asset.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
  });

  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return OutlinedButton(
      onPressed: isLoading ? null : onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: theme.colorScheme.surface,
        foregroundColor: theme.colorScheme.onSurface,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: isLoading
                ? CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: theme.colorScheme.primary,
                  )
                : SvgPicture.asset(AppAssets.googleLogo),
          ),
          const SizedBox(width: 12),
          Text(isLoading ? 'Signing in...' : 'Continue with Google'),
        ],
      ),
    );
  }
}
