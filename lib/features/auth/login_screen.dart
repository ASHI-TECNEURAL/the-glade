import 'package:flutter/material.dart';

import '../../design_system/glade_controls.dart';
import '../../design_system/glade_theme.dart';
import 'session_controller.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.session});
  final SessionController session;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _handle = TextEditingController(), _password = TextEditingController();
  bool _showPassword = false;

  @override
  void dispose() {
    _handle.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (widget.session.busy ||
        widget.session.status == SessionStatus.restoring ||
        !_form.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();
    await widget.session.login(_handle.text, _password.text);
  }

  Widget _formCard(BuildContext context, bool compact) {
    final session = widget.session;
    final checking = session.status == SessionStatus.restoring;
    final disabled = checking || session.busy;
    final colors = GladeColors.of(context);
    final text = Theme.of(context).textTheme;
    return GladePanel(
      padding: EdgeInsets.all(compact ? GladeSpace.xl : GladeSpace.xxl),
      child: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'WELCOME TO THE GLADE',
                style: text.labelMedium?.copyWith(
                  color: colors.sage,
                  letterSpacing: 1.8,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: GladeSpace.md),
              Semantics(
                header: true,
                child: Text('Welcome home.', style: text.headlineLarge),
              ),
              const SizedBox(height: GladeSpace.md),
              Text(
                'Sign in to your Kipp account and continue with Kipp.',
                style: text.bodyLarge?.copyWith(color: colors.muted),
              ),
              const SizedBox(height: GladeSpace.xxl),
              if (checking) ...[
                Semantics(
                  liveRegion: true,
                  child: Text(
                    'Checking your saved session…',
                    style: text.bodyMedium,
                  ),
                ),
                const SizedBox(height: GladeSpace.sm),
                LinearProgressIndicator(
                  color: colors.gold,
                  backgroundColor: colors.border,
                  minHeight: 2,
                ),
                const SizedBox(height: GladeSpace.xl),
              ],
              _LoginField(
                label: 'Email or username',
                hint: 'Enter your email or username',
                controller: _handle,
                enabled: !disabled,
                icon: Icons.person_outline_rounded,
                autofillHint: AutofillHints.username,
                validator: (value) => (value ?? '').trim().isEmpty
                    ? 'Enter your email or username.'
                    : null,
              ),
              const SizedBox(height: GladeSpace.xl),
              _LoginField(
                label: 'Password',
                hint: 'Enter your password',
                controller: _password,
                enabled: !disabled,
                icon: Icons.lock_outline_rounded,
                autofillHint: AutofillHints.password,
                obscureText: !_showPassword,
                onSubmitted: (_) => _submit(),
                suffix: IconButton(
                  tooltip: _showPassword ? 'Hide password' : 'Show password',
                  onPressed: disabled
                      ? null
                      : () => setState(() => _showPassword = !_showPassword),
                  icon: Icon(
                    _showPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                  ),
                ),
                validator: (value) =>
                    (value ?? '').isEmpty ? 'Enter your password.' : null,
              ),
              if (session.error != null && !checking) ...[
                const SizedBox(height: GladeSpace.xl),
                _SessionNotice(
                  message: session.error!,
                  onRetry:
                      session.status == SessionStatus.unavailable && !disabled
                      ? session.restore
                      : null,
                ),
              ],
              const SizedBox(height: GladeSpace.xxl),
              FilledButton(
                onPressed: disabled ? null : _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  visualDensity: VisualDensity.standard,
                  textStyle: text.titleMedium,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (session.busy) ...[
                      SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.forest,
                        ),
                      ),
                      const SizedBox(width: GladeSpace.md),
                    ],
                    Flexible(
                      child: Text(
                        session.busy ? 'Signing in…' : 'Sign in',
                        textAlign: TextAlign.center,
                      ),
                    ),
                    if (!session.busy) ...[
                      const SizedBox(width: GladeSpace.md),
                      const Icon(Icons.arrow_forward_rounded, size: 20),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) {
      final colors = GladeColors.of(context);
      final text = Theme.of(context).textTheme;
      final compact =
          MediaQuery.sizeOf(context).width < GladeSpace.phoneBreakpoint;
      return Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                compact
                    ? 'assets/glade/backgrounds/glade-portrait.webp'
                    : 'assets/glade/backgrounds/glade-landscape.webp',
                fit: BoxFit.cover,
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      colors.forest.withValues(alpha: .35),
                      colors.forest.withValues(alpha: .80),
                    ],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, bounds) {
                  // Flutter web can report a 1px surface during hot restart or
                  // viewport replacement. Wait for usable horizontal space.
                  if (bounds.maxWidth < 240 || bounds.maxHeight <= 0) {
                    return const SizedBox.shrink();
                  }
                  final wide = bounds.maxWidth >= 1000;
                  final padding = compact ? GladeSpace.lg : GladeSpace.xxl;
                  final headerTop = compact ? GladeSpace.lg : GladeSpace.xl;
                  final headerHeight = headerTop + 48 + GladeSpace.sm;
                  return SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            padding,
                            headerTop,
                            padding,
                            GladeSpace.sm,
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Image.asset(
                              'assets/glade/icons/kipp-logo-dark.webp',
                              width: 100,
                              height: 48,
                              fit: BoxFit.contain,
                              semanticLabel: 'Kipp',
                            ),
                          ),
                        ),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: (bounds.maxHeight - headerHeight).clamp(
                              0,
                              double.infinity,
                            ),
                          ),
                          child: Padding(
                            padding: EdgeInsets.all(padding),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: wide ? 1120 : 460,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (wide)
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.center,
                                              children: [
                                                Image.asset(
                                                  'assets/glade/sprites/kipp-0.webp',
                                                  width: double.infinity,
                                                  height: 340,
                                                  fit: BoxFit.contain,
                                                  excludeFromSemantics: true,
                                                ),
                                                const SizedBox(
                                                  height: GladeSpace.sm,
                                                ),
                                                Text(
                                                  'A little space\nto be yourself.',
                                                  textAlign: TextAlign.center,
                                                  style: text.headlineLarge
                                                      ?.copyWith(fontSize: 48),
                                                ),
                                                const SizedBox(
                                                  height: GladeSpace.lg,
                                                ),
                                                Text(
                                                  'Think, explore, and find what comes next.',
                                                  textAlign: TextAlign.center,
                                                  style: text.bodyLarge
                                                      ?.copyWith(
                                                        color: colors.ivory,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 64),
                                          SizedBox(
                                            width: 460,
                                            child: _formCard(context, false),
                                          ),
                                        ],
                                      )
                                    else
                                      _formCard(context, compact),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _LoginField extends StatelessWidget {
  const _LoginField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.enabled,
    required this.icon,
    required this.autofillHint,
    required this.validator,
    this.obscureText = false,
    this.suffix,
    this.onSubmitted,
  });
  final String label, hint, autofillHint;
  final TextEditingController controller;
  final bool enabled, obscureText;
  final IconData icon;
  final Widget? suffix;
  final FormFieldValidator<String> validator;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = GladeColors.of(context);
    final text = Theme.of(context).textTheme;
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: text.bodyMedium?.copyWith(
            color: colors.ivory,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: GladeSpace.sm),
        TextFormField(
          controller: controller,
          enabled: enabled,
          obscureText: obscureText,
          autocorrect: false,
          enableSuggestions: autofillHint != AutofillHints.password,
          autofillHints: [autofillHint],
          textInputAction: onSubmitted == null
              ? TextInputAction.next
              : TextInputAction.done,
          onFieldSubmitted: onSubmitted,
          style: text.bodyLarge,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: text.bodyMedium?.copyWith(
              color: colors.muted.withValues(alpha: .7),
            ),
            filled: true,
            fillColor: colors.forest,
            isDense: false,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 18,
            ),
            prefixIcon: Icon(icon, size: 20, color: colors.sage),
            suffixIcon: suffix,
            border: border(colors.border),
            enabledBorder: border(colors.border),
            disabledBorder: border(colors.border.withValues(alpha: .5)),
            focusedBorder: border(colors.gold, 1.5),
            errorBorder: border(Theme.of(context).colorScheme.error),
            focusedErrorBorder: border(
              Theme.of(context).colorScheme.error,
              1.5,
            ),
            errorMaxLines: 3,
          ),
        ),
      ],
    );
  }
}

class _SessionNotice extends StatelessWidget {
  const _SessionNotice({required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) {
    final colors = GladeColors.of(context);
    return Container(
      padding: const EdgeInsets.all(GladeSpace.md),
      decoration: BoxDecoration(
        color: colors.gold.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.gold.withValues(alpha: .24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, size: 18, color: colors.gold),
              const SizedBox(width: GladeSpace.sm),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    message,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ),
            ],
          ),
          if (onRetry != null)
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry session check'),
            ),
        ],
      ),
    );
  }
}
