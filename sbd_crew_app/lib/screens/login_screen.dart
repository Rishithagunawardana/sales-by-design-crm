import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_client.dart';
import '../services/device_services.dart';
import '../state/crew_state.dart';
import '../theme/sbd_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  bool _biometricSupported = true;
  String? _errorMsg;
  bool _prefLoaded = false;

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    final avail = await DeviceServices.isBiometricAvailable();
    if (mounted) {
      setState(() => _biometricSupported = avail);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_prefLoaded) {
      _prefLoaded = true;
      _loadSavedEmail();
    }
  }

  Future<void> _loadSavedEmail() async {
    final st = CrewStateScope.of(context);
    final saved = await st.api.getSavedCredentials();
    final email = (saved['email'] as String? ?? '').trim();
    if (email.isNotEmpty && mounted) {
      _emailCtrl.text = email;
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSignIn(CrewState st) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _errorMsg = null;
    });
    final err = await st.signInWithCredentials(
      _emailCtrl.text.trim(),
      _passCtrl.text,
    );
    if (mounted) {
      setState(() {
        _busy = false;
        _errorMsg = err;
      });
    }
  }

  Future<void> _handleBiometrics(CrewState st) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _errorMsg = null;
    });
    final err = await st.signInWithBiometrics(
      fallbackEmail: _emailCtrl.text.trim(),
      fallbackPassword: _passCtrl.text,
    );
    if (mounted) {
      setState(() {
        _busy = false;
        _errorMsg = err;
      });
    }
  }

  void _showServerSettings(BuildContext context, CrewState st) {
    final ctrl = TextEditingController(text: st.api.baseUrl);
    String? testResult;
    bool? testOk;
    bool testing = false;

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            Future<void> runTest() async {
              setModalState(() {
                testing = true;
                testResult = null;
              });
              await st.api.setBaseUrl(ctrl.text);
              final ok = await st.api.testConnection();
              setModalState(() {
                testing = false;
                testOk = ok;
                testResult = ok
                    ? 'Connected to Sales by Design PHP API!'
                    : 'Could not reach ${st.api.baseUrl}/api/crew_app.php';
              });
              setState(() {});
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                0,
                20,
                20 + MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.dns_outlined, color: SbdColors.cobalt),
                      SizedBox(width: 8),
                      Text(
                        'Backend Server URL',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Point the app to your Sales by Design PHP CRM backend.',
                    style: TextStyle(fontSize: 13, color: SbdColors.mutedLight),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: ctrl,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'API Base URL',
                      hintText: 'https://portal.salebydesignhomes.com.au',
                      prefixIcon: Icon(Icons.link_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.public_rounded, size: 16),
                        label: const Text('Live Portal'),
                        onPressed: () => setModalState(
                          () => ctrl.text = SbdApiClient.defaultLiveBaseUrl,
                        ),
                      ),
                      ActionChip(
                        label: const Text('Localhost (:8000)'),
                        onPressed: () => setModalState(
                          () => ctrl.text = 'http://localhost:8000',
                        ),
                      ),
                      ActionChip(
                        label: const Text('Emulator (10.0.2.2:8000)'),
                        onPressed: () => setModalState(
                          () => ctrl.text = 'http://10.0.2.2:8000',
                        ),
                      ),
                    ],
                  ),
                  if (testResult != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: testOk == true
                            ? SbdColors.emeraldSoft
                            : SbdColors.crimsonSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            testOk == true
                                ? Icons.check_circle_rounded
                                : Icons.error_outline_rounded,
                            color: testOk == true
                                ? SbdColors.emerald
                                : SbdColors.crimson,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              testResult!,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: testOk == true
                                    ? SbdColors.emeraldDark
                                    : SbdColors.crimsonDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: testing ? null : runTest,
                          icon: testing
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.wifi_tethering_rounded, size: 18),
                          label: const Text('Test'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: SbdBigButton(
                          label: 'Save Server',
                          tone: BigButtonTone.cobalt,
                          onPressed: () async {
                            await st.api.setBaseUrl(ctrl.text);
                            if (ctx.mounted) Navigator.pop(ctx);
                            setState(() {});
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = CrewStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: SbdColors.obsidian,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0D1017), Color(0xFF171D28), Color(0xFF0F131C)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Architectural Obsidian Luxury Brand Hero
                Expanded(
                  flex: 4,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.topRight,
                          child: InkWell(
                            onTap: () => _showServerSettings(context, st),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.07),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: SbdColors.gold.withOpacity(0.35),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: const BoxDecoration(
                                      color: SbdColors.emeraldBright,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 185),
                                    child: Text(
                                      st.api.baseUrl.replaceFirst(
                                          RegExp(r'^https?://'), ''),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.8),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Icon(
                                    Icons.tune_rounded,
                                    size: 13,
                                    color: Colors.white.withOpacity(0.65),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        // Crisp White Official Wordmark (inverted from black PNG)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: ColorFiltered(
                            colorFilter: const ColorFilter.mode(
                              Colors.white,
                              BlendMode.srcIn,
                            ),
                            child: Image.asset(
                              'assets/logo.png',
                              height: 62,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Text(
                                'SALE BY DESIGN HOMES',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        // Champagne Gold Accent Divider
                        Container(
                          width: 48,
                          height: 3,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                SbdColors.goldBright,
                                SbdColors.emeraldBright,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'FIELD LOGISTICS & CREW OPERATIONS',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.65),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.8,
                          ),
                        ),
                        const Spacer(),
                      ],
                    ),
                  ),
                ),

                // Elevated Architectural Sign-In Sheet
                Expanded(
                  flex: 6,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
                    decoration: BoxDecoration(
                      color:
                          isDark ? SbdColors.surfaceDark : SbdColors.surfaceLight,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.32),
                          blurRadius: 28,
                          offset: const Offset(0, -6),
                        ),
                      ],
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Crew Sign In',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Sign in to sync today\'s assigned truck run from CRM',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: isDark
                                  ? SbdColors.mutedDark
                                  : SbdColors.mutedLight,
                            ),
                          ),
                          if (_errorMsg != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: SbdColors.crimsonSoft,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: SbdColors.crimson.withOpacity(0.35),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: SbdColors.crimson,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _errorMsg!,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: SbdColors.crimsonDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 22),
                          Text(
                            'EMAIL ADDRESS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                              color: isDark
                                  ? SbdColors.mutedDark
                                  : SbdColors.mutedLight,
                            ),
                          ),
                          const SizedBox(height: 7),
                          TextField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              prefixIcon:
                                  Icon(Icons.mail_outline_rounded, size: 19),
                              hintText: 'you@salebydesignhomes.com.au',
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'PASSWORD',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                              color: isDark
                                  ? SbdColors.mutedDark
                                  : SbdColors.mutedLight,
                            ),
                          ),
                          const SizedBox(height: 7),
                          TextField(
                            controller: _passCtrl,
                            obscureText: _obscure,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) =>
                                _busy ? null : _handleSignIn(st),
                            decoration: InputDecoration(
                              prefixIcon:
                                  const Icon(Icons.lock_outline_rounded, size: 19),
                              hintText: 'Enter your CRM password',
                              suffixIcon: IconButton(
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                                icon: Icon(
                                  _obscure
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          SbdBigButton(
                            label: _busy ? 'Signing In...' : 'Sign In',
                            trailingIcon:
                                _busy ? null : Icons.arrow_forward_rounded,
                            tone: BigButtonTone.obsidian,
                            onPressed: _busy ? null : () => _handleSignIn(st),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: OutlinedButton.icon(
                              onPressed:
                                  _busy ? null : () => _handleBiometrics(st),
                              icon: Icon(
                                Icons.fingerprint_rounded,
                                size: 21,
                                color: _biometricSupported
                                    ? (isDark
                                        ? const Color(0xFF5B9BD5)
                                        : SbdColors.cobalt)
                                    : SbdColors.mutedLight,
                              ),
                              label: Text(
                                _biometricSupported
                                    ? 'Unlock with Fingerprint / Face ID'
                                    : 'Unlock with Device Security',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
