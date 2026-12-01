// =============================================================================
// SignupScreen
// -----------------------------------------------------------------------------
// Purpose:
//   Captures email + phone for a brand-new account, sends an OTP via
//   ApiService.register(), verifies it with verifyEmail(), then dispatches
//   the user into either the employee or employer registration wizard
//   depending on AppState.userRole.
//
// Navigation:
//   In:  from RoleSelectionScreen (which set AppState.userRole).
//   Out: -> RegistrationWizardScreen  (employee role)
//        -> EmployerOtpScreen         (employer role)
//        -> MainShell                 (already logged in / resume)
//
// Key state:
//   ApiService.register() / verifyEmail() -> JWT stored in secure storage.
//   AppState.setUserRole() must be set BEFORE reaching this screen.
//
// Editing tips:
//   - _sendOtp() blocks the button with _isSending while in flight.
//   - Country-code picker is hardcoded; switch to a config-driven dropdown
//     by calling ApiService.getCountries() and populating _countries.
//   - The OTP dialog itself lives in ui/widgets/otp_dialog.dart.
// =============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';
import '../widgets/otp_dialog.dart';
import '../../services/api_service.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _verifyPasswordController = TextEditingController();
  final _phoneController = TextEditingController();

  final _countryCodeController = TextEditingController(text: '255');
  final _countryCodeFocusNode = FocusNode();

  // ✅ Password visibility toggles
  bool _obscurePassword = true;
  bool _obscureVerifyPassword = true;
  String _otpChannel = 'email';

  // Country data from backend
  List<Map<String, dynamic>> _countries = [];
  String _selectedCountryCode = '255'; // default Tanzania
  String _selectedCountryId = '';
  bool _isLoadingCountries = true;

  @override
  void initState() {
    super.initState();
    _fetchCountries();
  }

  Future<void> _fetchCountries() async {
    final result = await ApiService.getCountries();

    if (!mounted) return;

    setState(() {
      _countries = result;
      _isLoadingCountries = false;

      if (_countries.isNotEmpty) {
        // Set default to Tanzania (or first in list)
        final tz = _countries.firstWhere(
          (c) => c['iso_code_2'] == 'TZ',
          orElse: () => _countries.first,
        );

        final code = (tz['phone_code'] ?? '+255').toString();

        _selectedCountryCode = code.replaceAll('+', '');
        _selectedCountryId = (tz['id'] ?? '').toString();

        _countryCodeController.text = _selectedCountryCode;
      }
    });
  }

  void _onRegisterTap() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final verifyPassword = _verifyPasswordController.text.trim();
    final phoneNumber = _phoneController.text.trim();

    // Validation
    if (email.isEmpty ||
        password.isEmpty ||
        verifyPassword.isEmpty ||
        phoneNumber.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields'),
        ),
      );
      return;
    }

    if (password != verifyPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Passwords do not match'),
        ),
      );
      return;
    }

    // Password validation
    if (password.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password must be at least 8 characters'),
        ),
      );
      return;
    }

    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Password must contain at least one uppercase letter',
          ),
        ),
      );
      return;
    }

    if (!RegExp(r'[a-z]').hasMatch(password)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Password must contain at least one lowercase letter',
          ),
        ),
      );
      return;
    }

    if (!RegExp(r'[0-9]').hasMatch(password)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Password must contain at least one number',
          ),
        ),
      );
      return;
    }

    if (!RegExp(r'''[!@#$%^&*()_+\-=\[\]{};:'",.<>/?|]''')
        .hasMatch(password)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Password must contain at least one special character',
          ),
        ),
      );
      return;
    }

    if (phoneNumber.length < 7) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid phone number'),
        ),
      );
      return;
    }

    final appState = Provider.of<AppState>(
      context,
      listen: false,
    );

    appState.setApiLoading(true);
    appState.setApiError(null);

    // Extract country code without '+'
    final countryCodeNumber =
        _selectedCountryCode.replaceAll('+', '');

    try {
      final result = await ApiService.register(
        email: email,
        password: password,
        role: appState.userRole == 'employer' ? 'EMPLOYER' : 'EMPLOYEE',
        phoneCountryCode: countryCodeNumber,
        phoneNumber: phoneNumber,
        otpChannel: _otpChannel,
      );

      if (mounted) {
        if (result['success'] == true) {
          appState.setRegisteredEmail(email);

          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => OtpDialog(otpChannel: _otpChannel),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result['message'] ?? 'Registration failed.',
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.toString().replaceAll('Exception: ', ''),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        appState.setApiLoading(false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context, listen: false);
    final isEmployer = appState.userRole == 'employer';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: AppColors.text,
            ),
            onPressed: () => appState.navigateTo('roleSelection'),
          ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Logo & Title
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isEmployer
                          ? Icons.business_rounded
                          : Icons.security_rounded,
                      color: AppColors.orange,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'GRMS',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              Text(
                isEmployer ? 'Create Employer Account' : 'Create an Account',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),

              const SizedBox(height: 6),

              const Text(
                'Start your journey with GRMS today.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.muted,
                ),
              ),

              const SizedBox(height: 32),

              // ---- Email ----
              const Text(
                'Email address',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),

              const SizedBox(height: 6),

              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  hintText: 'john@example.com',
                  hintStyle: const TextStyle(
                    color: AppColors.faint,
                    fontSize: 13.5,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: AppColors.border,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: AppColors.border,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              const Text(
                'Receive verification code via',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment<String>(
                    value: 'email',
                    icon: Icon(Icons.email_outlined),
                    label: Text('Email'),
                  ),
                  ButtonSegment<String>(
                    value: 'sms',
                    icon: Icon(Icons.sms_outlined),
                    label: Text('SMS'),
                  ),
                ],
                selected: {_otpChannel},
                onSelectionChanged: (selection) {
                  setState(() => _otpChannel = selection.first);
                },
              ),

              const SizedBox(height: 16),

              // ---- Phone Number with Editable Country Code ----
              const Text(
                'Phone Number',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),

              const SizedBox(height: 6),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ---- Country Code ----
                  SizedBox(
                    width: 145,
                    height: 48,
                    child: _isLoadingCountries
                        ? Container(
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: AppColors.border,
                              ),
                              borderRadius:
                                  BorderRadius.circular(10),
                            ),
                            child: const Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          )
                        : RawAutocomplete<
                            Map<String, dynamic>>(
                            textEditingController:
                                _countryCodeController,
                            focusNode:
                                _countryCodeFocusNode,

                            displayStringForOption:
                                (country) {
                              final code =
                                  (country['phone_code'] ??
                                          '')
                                      .toString()
                                      .replaceAll('+', '');

                              return code;
                            },

                            optionsBuilder:
                                (TextEditingValue value) {
                              final input = value.text
                                  .trim()
                                  .replaceAll('+', '')
                                  .toLowerCase();

                              if (input.isEmpty) {
                                return _countries;
                              }

                              return _countries.where(
                                (country) {
                                  final code =
                                      (country['phone_code'] ??
                                              '')
                                          .toString()
                                          .replaceAll('+', '')
                                          .toLowerCase();

                                  final iso =
                                      (country['iso_code_2'] ??
                                              '')
                                          .toString()
                                          .toLowerCase();

                                  final name =
                                      (country['name'] ?? '')
                                          .toString()
                                          .toLowerCase();

                                  return code
                                          .startsWith(input) ||
                                      iso.startsWith(input) ||
                                      name.startsWith(input);
                                },
                              );
                            },

                            onSelected: (country) {
                              final code =
                                  (country['phone_code'] ??
                                          '+255')
                                      .toString()
                                      .replaceAll('+', '');

                              setState(() {
                                _selectedCountryCode =
                                    code;

                                _selectedCountryId =
                                    (country['id'] ?? '')
                                        .toString();

                                _countryCodeController
                                    .text = code;

                                _countryCodeController
                                        .selection =
                                    TextSelection
                                        .fromPosition(
                                  TextPosition(
                                    offset: code.length,
                                  ),
                                );
                              });

                              _countryCodeFocusNode
                                  .unfocus();
                            },

                            fieldViewBuilder: (
                              context,
                              controller,
                              focusNode,
                              onFieldSubmitted,
                            ) {
                              return TextField(
                                controller: controller,
                                focusNode: focusNode,
                                keyboardType:
                                    TextInputType.phone,

                                onChanged: (value) {
                                  final typedCode = value
                                      .trim()
                                      .replaceAll('+', '');

                                  final matches =
                                      _countries.where(
                                    (country) {
                                      final countryCode =
                                          (country[
                                                      'phone_code'] ??
                                                  '')
                                              .toString()
                                              .replaceAll(
                                                  '+', '');

                                      return countryCode ==
                                          typedCode;
                                    },
                                  );

                                  if (matches.isNotEmpty) {
                                    final country =
                                        matches.first;

                                    setState(() {
                                      _selectedCountryCode =
                                          typedCode;

                                      _selectedCountryId =
                                          (country['id'] ??
                                                  '')
                                              .toString();
                                    });
                                  } else {
                                    _selectedCountryCode =
                                        typedCode;

                                    _selectedCountryId =
                                        '';
                                  }
                                },

                                decoration:
                                    InputDecoration(
                                  prefixText: '+ ',
                                  hintText: '255',
                                  hintStyle:
                                      const TextStyle(
                                    color:
                                        AppColors.faint,
                                    fontSize: 13.5,
                                  ),
                                  contentPadding:
                                      const EdgeInsets
                                          .symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                  suffixIcon:
                                      GestureDetector(
                                    onTap: () {
                                      _countryCodeFocusNode
                                          .requestFocus();

                                      if (_countryCodeController
                                          .text.isNotEmpty) {
                                        _countryCodeController
                                            .selection =
                                            TextSelection(
                                          baseOffset: 0,
                                          extentOffset:
                                              _countryCodeController
                                                  .text.length,
                                        );
                                      }
                                    },
                                    child: const Icon(
                                      Icons
                                          .arrow_drop_down,
                                    ),
                                  ),
                                  border:
                                      OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius
                                            .circular(10),
                                    borderSide:
                                        const BorderSide(
                                      color:
                                          AppColors.border,
                                    ),
                                  ),
                                  enabledBorder:
                                      OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius
                                            .circular(10),
                                    borderSide:
                                        const BorderSide(
                                      color:
                                          AppColors.border,
                                    ),
                                  ),
                                  focusedBorder:
                                      OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius
                                            .circular(10),
                                    borderSide:
                                        const BorderSide(
                                      color:
                                          AppColors.primary,
                                    ),
                                  ),
                                ),
                              );
                            },

                            optionsViewBuilder: (
                              context,
                              onSelected,
                              options,
                            ) {
                              final optionList =
                                  options.toList();

                              return Align(
                                alignment:
                                    Alignment.topLeft,
                                child: Material(
                                  elevation: 5,
                                  borderRadius:
                                      BorderRadius
                                          .circular(10),
                                  child: SizedBox(
                                    width: 240,
                                    child:
                                        ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(
                                        maxHeight: 250,
                                      ),
                                      child:
                                          ListView.builder(
                                        padding:
                                            EdgeInsets.zero,
                                        shrinkWrap: true,
                                        itemCount:
                                            optionList
                                                .length,
                                        itemBuilder:
                                            (context,
                                                index) {
                                          final country =
                                              optionList[
                                                  index];

                                          final code =
                                              (country[
                                                          'phone_code'] ??
                                                      '')
                                                  .toString();

                                          final iso =
                                              (country[
                                                          'iso_code_2'] ??
                                                      '')
                                                  .toString();

                                          final name =
                                              (country[
                                                          'name'] ??
                                                      '')
                                                  .toString();

                                          return InkWell(
                                            onTap: () {
                                              onSelected(
                                                  country);
                                            },
                                            child:
                                                Padding(
                                              padding:
                                                  const EdgeInsets
                                                      .symmetric(
                                                horizontal:
                                                    14,
                                                vertical:
                                                    12,
                                              ),
                                              child: Row(
                                                children: [
                                                  SizedBox(
                                                    width:
                                                        65,
                                                    child:
                                                        Text(
                                                      code,
                                                      style:
                                                          const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                  Expanded(
                                                    child:
                                                        Text(
                                                      name.isNotEmpty
                                                          ? '$name ($iso)'
                                                          : iso,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),

                  const SizedBox(width: 8),

                  // ---- Phone Number ----
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: TextField(
                        controller: _phoneController,
                        keyboardType:
                            TextInputType.phone,
                        decoration: InputDecoration(
                          hintText: '712345678',
                          hintStyle: const TextStyle(
                            color: AppColors.faint,
                            fontSize: 13.5,
                          ),
                          contentPadding:
                              const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(10),
                            borderSide:
                                const BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          enabledBorder:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(10),
                            borderSide:
                                const BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          focusedBorder:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(10),
                            borderSide:
                                const BorderSide(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // ---- Password ----
              const Text(
                'Password',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),

              const SizedBox(height: 6),

              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword, // ✅ uses state
                decoration: InputDecoration(
                  hintText: '••••••••••',
                  hintStyle: const TextStyle(
                    color: AppColors.faint,
                    fontSize: 13.5,
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: AppColors.border,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: AppColors.border,
                    ),
                  ),
                  // ✅ Eye toggle
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: AppColors.faint,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword =
                            !_obscurePassword;
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ---- Verify Password ----
              const Text(
                'Verify Password',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),

              const SizedBox(height: 6),

              TextField(
                controller:
                    _verifyPasswordController,
                obscureText:
                    _obscureVerifyPassword, // ✅ uses state
                decoration: InputDecoration(
                  hintText: '••••••••••',
                  hintStyle: const TextStyle(
                    color: AppColors.faint,
                    fontSize: 13.5,
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: AppColors.border,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: AppColors.border,
                    ),
                  ),
                  // ✅ Eye toggle
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureVerifyPassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: AppColors.faint,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscureVerifyPassword =
                            !_obscureVerifyPassword;
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // ---- Register Button ----
              appState.isApiLoading
                  ? const Center(
                      child:
                          CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : ElevatedButton(
                      onPressed: _onRegisterTap,
                      style:
                          ElevatedButton.styleFrom(
                        backgroundColor:
                            AppColors.primary,
                        foregroundColor:
                            Colors.white,
                        padding:
                            const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                        shape:
                            RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(
                                  10),
                        ),
                        elevation: 2,
                      ),
                      child: const Row(
                        mainAxisAlignment:
                            MainAxisAlignment.center,
                        children: [
                          Text(
                            'Register',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight:
                                  FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(
                            Icons
                                .arrow_forward_rounded,
                            size: 18,
                          ),
                        ],
                      ),
                    ),

              const SizedBox(height: 20),

              // ---- Login Link ----
              Center(
                child: GestureDetector(
                  onTap: () =>
                      appState.navigateTo('login'),
                  child: const Text.rich(
                    TextSpan(
                      text:
                          'Already have an account? ',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.muted,
                      ),
                      children: [
                        TextSpan(
                          text: 'Sign In',
                          style: TextStyle(
                            color:
                                AppColors.primary,
                            fontWeight:
                                FontWeight.w800,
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
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _verifyPasswordController.dispose();
    _phoneController.dispose();

    _countryCodeController.dispose();
    _countryCodeFocusNode.dispose();

    super.dispose();
  }
}
