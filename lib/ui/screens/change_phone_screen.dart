import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';
import '../../services/api_service.dart';

class ChangePhoneScreen extends StatefulWidget {
  const ChangePhoneScreen({super.key});

  @override
  State<ChangePhoneScreen> createState() => _ChangePhoneScreenState();
}

class _ChangePhoneScreenState extends State<ChangePhoneScreen> {
  final TextEditingController _phoneController = TextEditingController();

  final TextEditingController _countryCodeController = TextEditingController();

  final FocusNode _countryFocusNode = FocusNode();

  bool _isLoading = false;
  bool _isLoadingCountries = true;

  String? _error;

  List<Map<String, dynamic>> _countries = [];

  String _selectedCountryCode = '255';
  String _selectedCountryName = 'Tanzania';

  @override
  void initState() {
    super.initState();
    _loadCountries();
  }

  Future<void> _loadCountries() async {
    try {
      final countries = await ApiService.getCountries();

      if (!mounted) return;

      String selectedCode = '255';
      String selectedName = 'Tanzania';

      if (countries.isNotEmpty) {
        final tz = countries.firstWhere(
          (country) => country['iso_code_2'] == 'TZ',
          orElse: () => countries.first,
        );

        final code = tz['phone_code']?.toString() ?? '+255';

        selectedCode = code.replaceAll('+', '').trim();
        selectedName = tz['name']?.toString() ?? '';
      }

      setState(() {
        _countries = countries;
        _selectedCountryCode = selectedCode;
        _selectedCountryName = selectedName;
        _countryCodeController.text = '+$selectedCode';
        _isLoadingCountries = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _selectedCountryCode = '255';
        _selectedCountryName = 'Tanzania';
        _countryCodeController.text = '+255';
        _isLoadingCountries = false;
      });
    }
  }

  void _matchTypedCountryCode(String value) {
    final input = value.replaceAll('+', '').trim();

    if (input.isEmpty) {
      setState(() {
        _selectedCountryCode = '';
        _selectedCountryName = '';
      });
      return;
    }

    final matches = _countries.where((country) {
      final code = (country['phone_code'] ?? '')
          .toString()
          .replaceAll('+', '')
          .trim();

      return code == input;
    }).toList();

    if (matches.isNotEmpty) {
      final country = matches.first;

      setState(() {
        _selectedCountryCode = input;
        _selectedCountryName = country['name']?.toString() ?? '';
        _error = null;
      });
    } else {
      setState(() {
        _selectedCountryCode = input;
        _selectedCountryName = '';
      });
    }
  }

  Future<void> _updatePhone() async {
    final phone = _phoneController.text.trim();

    final typedCode = _countryCodeController.text.replaceAll('+', '').trim();

    if (typedCode.isEmpty) {
      setState(() {
        _error = 'Please select or enter a country code';
      });
      return;
    }

    final matchingCountry = _countries.where((country) {
      final code = (country['phone_code'] ?? '')
          .toString()
          .replaceAll('+', '')
          .trim();

      return code == typedCode;
    }).toList();

    if (matchingCountry.isEmpty) {
      setState(() {
        _error = 'Please enter a valid country code';
      });
      return;
    }

    if (phone.isEmpty || phone.length < 7) {
      setState(() {
        _error = 'Please enter a valid phone number';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
      _selectedCountryCode = typedCode;
    });

    try {
      final result = await ApiService.changePhone(
        countryCode: _selectedCountryCode,
        phoneNumber: phone,
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      if (result['success'] == true) {
        _showSuccessDialog();
      } else {
        setState(() {
          _error = result['message'] ?? 'Failed to change phone';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = 'Failed to change phone number';
      });
    }
  }

  void _showSuccessDialog() {
    final appState = Provider.of<AppState>(context, listen: false);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 28),
            SizedBox(width: 8),
            Text(
              'Phone Updated',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        content: const Text(
          'Your phone number has been changed successfully.',
          style: TextStyle(fontSize: 14, color: AppColors.muted),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              // Close ONLY the success dialog
              Navigator.of(ctx).pop();

              // Return to MainShell and open Settings tab
              if (appState.userRole?.toUpperCase() == 'EMPLOYER') {
                appState.navigateTo('employerDashboard');
              } else {
                appState.setBottomTab(3);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Done',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _countryCodeController.dispose();
    _countryFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context, listen: false);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.text),
          onPressed: () {
            if (appState.userRole?.toUpperCase() == 'EMPLOYER') {
              appState.navigateTo('employerDashboard');
            } else {
              appState.setBottomTab(3);
            }
          },
        ),
        title: const Text(
          'Change Phone',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Enter your new phone number. It will be updated immediately.',
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),

              const SizedBox(height: 16),

              const Text(
                'Phone number',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),

              const SizedBox(height: 4),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 135,
                    child: _isLoadingCountries
                        ? const SizedBox(
                            height: 52,
                            child: Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          )
                        : RawAutocomplete<Map<String, dynamic>>(
                            textEditingController: _countryCodeController,
                            focusNode: _countryFocusNode,

                            displayStringForOption: (country) {
                              final code =
                                  country['phone_code']?.toString() ?? '+255';

                              final cleanCode = code.replaceAll('+', '').trim();

                              return '+$cleanCode';
                            },

                            optionsBuilder:
                                (TextEditingValue textEditingValue) {
                                  final input = textEditingValue.text
                                      .toLowerCase()
                                      .replaceAll('+', '')
                                      .trim();

                                  if (input.isEmpty) {
                                    return _countries;
                                  }

                                  return _countries.where((country) {
                                    final name = (country['name'] ?? '')
                                        .toString()
                                        .toLowerCase();

                                    final iso = (country['iso_code_2'] ?? '')
                                        .toString()
                                        .toLowerCase();

                                    final code = (country['phone_code'] ?? '')
                                        .toString()
                                        .replaceAll('+', '')
                                        .toLowerCase()
                                        .trim();

                                    return name.contains(input) ||
                                        iso.contains(input) ||
                                        code.contains(input);
                                  }).toList();
                                },

                            fieldViewBuilder:
                                (
                                  context,
                                  textEditingController,
                                  focusNode,
                                  onFieldSubmitted,
                                ) {
                                  return TextField(
                                    controller: textEditingController,
                                    focusNode: focusNode,
                                    keyboardType: TextInputType.phone,
                                    decoration: InputDecoration(
                                      hintText: '+255',
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 14,
                                          ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      suffixIcon: const Icon(
                                        Icons.arrow_drop_down,
                                      ),
                                    ),
                                    onChanged: _matchTypedCountryCode,
                                  );
                                },

                            optionsViewBuilder: (context, onSelected, options) {
                              return Align(
                                alignment: Alignment.topLeft,
                                child: Material(
                                  elevation: 4,
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    width: 300,
                                    constraints: const BoxConstraints(
                                      maxHeight: 250,
                                    ),
                                    child: ListView.builder(
                                      padding: EdgeInsets.zero,
                                      shrinkWrap: true,
                                      itemCount: options.length,
                                      itemBuilder: (context, index) {
                                        final country = options.elementAt(
                                          index,
                                        );

                                        final name =
                                            country['name']?.toString() ??
                                            'Unknown';

                                        final iso =
                                            country['iso_code_2']?.toString() ??
                                            '';

                                        final code =
                                            country['phone_code']?.toString() ??
                                            '';

                                        final cleanCode = code
                                            .replaceAll('+', '')
                                            .trim();

                                        return InkWell(
                                          onTap: () {
                                            onSelected(country);
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 12,
                                            ),
                                            child: Row(
                                              children: [
                                                SizedBox(
                                                  width: 65,
                                                  child: Text(
                                                    '+$cleanCode',
                                                    style: const TextStyle(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                                Expanded(
                                                  child: Text(
                                                    '$name ($iso)',
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 14,
                                                    ),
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
                              );
                            },

                            onSelected: (selected) {
                              final code =
                                  selected['phone_code']?.toString() ?? '';

                              final cleanCode = code.replaceAll('+', '').trim();

                              final name = selected['name']?.toString() ?? '';

                              setState(() {
                                _selectedCountryCode = cleanCode;
                                _selectedCountryName = name;
                                _countryCodeController.text = '+$cleanCode';
                                _error = null;
                              });

                              _countryFocusNode.unfocus();
                            },
                          ),
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        hintText: '712345678',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onChanged: (_) {
                        if (_error != null) {
                          setState(() {
                            _error = null;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),

              if (_selectedCountryName.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  '$_selectedCountryName (+$_selectedCountryCode)',
                  style: const TextStyle(fontSize: 11, color: AppColors.muted),
                ),
              ],

              if (_error != null) ...[
                const SizedBox(height: 6),
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ],

              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: _isLoading || _isLoadingCountries
                    ? null
                    : _updatePhone,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Update Phone Number',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
