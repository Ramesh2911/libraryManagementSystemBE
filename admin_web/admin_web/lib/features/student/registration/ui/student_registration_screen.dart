import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/admin_colors.dart';
import '../../../../app/theme/admin_theme.dart';

class StudentRegistrationScreen extends StatefulWidget {
  const StudentRegistrationScreen({
    super.key,
    this.initialPhone = '9876543210',
  });

  /// The verified phone number carried over from the OTP verification step.
  final String initialPhone;

  @override
  State<StudentRegistrationScreen> createState() =>
      _StudentRegistrationScreenState();
}

class _StudentRegistrationScreenState extends State<StudentRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();

  // Text Controllers
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _whatsappController;
  late final TextEditingController _emailController;
  late final TextEditingController _courseController;
  late final TextEditingController _emergencyController;

  // Form State
  bool _sameAsMobile = true;
  String _selectedGender = 'male'; // 'male', 'female', 'other'
  String _selectedDocumentType = 'idProof'; // 'idProof', 'collegeId'
  String? _selectedDocumentName;
  String? _selectedDocumentSize;
  String? _selectedPhotoName;
  bool _termsAccepted = true;
  bool _isSubmitting = false;

  static const List<String> _courseSuggestions = [
    'Civil Services / UPSC',
    'State PSC',
    'NEET / Medical',
    'JEE / Engineering',
    'CA / Commerce',
    'Banking & SSC',
    'Postgraduate / Research',
    'Other Competitive Exam',
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController(text: widget.initialPhone);
    _whatsappController = TextEditingController(text: widget.initialPhone);
    _emailController = TextEditingController();
    _courseController = TextEditingController(text: 'Civil Services / UPSC');
    _emergencyController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _whatsappController.dispose();
    _emailController.dispose();
    _courseController.dispose();
    _emergencyController.dispose();
    super.dispose();
  }

  void _showSnack(
    String title,
    String message, {
    Color backgroundColor = AdminColors.successLight,
    Color textColor = AdminColors.textPrimary,
  }) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: backgroundColor,
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(message, style: TextStyle(fontSize: 12, color: textColor)),
            ],
          ),
        ),
      );
  }

  Future<void> _pickProfilePhoto() async {
    final source = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Select Profile Photo',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AdminColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: AdminColors.primary,
                ),
                title: const Text('Take a photo with Camera'),
                onTap: () => Navigator.pop(ctx, 'camera'),
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AdminColors.primary,
                ),
                title: const Text('Choose from Gallery'),
                onTap: () => Navigator.pop(ctx, 'gallery'),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null || !mounted) return;

    setState(() {
      _selectedPhotoName =
          'student_avatar_${source == 'camera' ? 'camera' : 'gallery'}.jpg';
    });
    _showSnack('Photo Selected', 'Profile avatar ready for upload.');
  }

  Future<void> _pickDocumentFile() async {
    final sample = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Attach Identity Document',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AdminColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Demo mode: choose a sample file to attach.',
                style: TextStyle(
                  fontSize: 12,
                  color: AdminColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(
                  Icons.description_outlined,
                  color: AdminColors.primary,
                ),
                title: const Text('aadhaar_card_proof.pdf'),
                subtitle: const Text('1.2 MB'),
                onTap: () => Navigator.pop(ctx, 'aadhaar_card_proof.pdf'),
              ),
              ListTile(
                leading: const Icon(
                  Icons.image_outlined,
                  color: AdminColors.primary,
                ),
                title: const Text('college_id_card.jpg'),
                subtitle: const Text('860 KB'),
                onTap: () => Navigator.pop(ctx, 'college_id_card.jpg'),
              ),
            ],
          ),
        ),
      ),
    );

    if (sample == null || !mounted) return;

    setState(() {
      _selectedDocumentName = sample;
      _selectedDocumentSize = sample.endsWith('.pdf') ? '1.2 MB' : '860 KB';
    });
    _showSnack('Document Attached', 'Identity document attached successfully.');
  }

  void _onSameAsMobileToggled(bool? value) {
    setState(() {
      _sameAsMobile = value ?? false;
      if (_sameAsMobile) {
        _whatsappController.text = _phoneController.text;
      }
    });
  }

  Future<void> _submitRegistration() async {
    if (!_formKey.currentState!.validate()) {
      _showSnack(
        'Incomplete Details',
        'Please review and fill in all mandatory fields.',
        backgroundColor: const Color(0xFFFEE2E2),
        textColor: const Color(0xFFB91C1C),
      );
      return;
    }

    if (!_termsAccepted) {
      _showSnack(
        'Terms Required',
        'Please accept the library terms and code of conduct to proceed.',
        backgroundColor: const Color(0xFFFEF3C7),
        textColor: const Color(0xFF92400E),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    // Simulate API registration call (matches POST /student/register-profile)
    await Future.delayed(const Duration(milliseconds: 900));

    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
    });

    _showSnack(
      'Registration Complete! 🎉',
      'Welcome to LIBWORK, ${_nameController.text.trim()}. Your student profile is active.',
    );

    // Close the registration flow and return to the launch screen.
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AdminTheme.lightTheme,
      child: Scaffold(
        backgroundColor: AdminColors.background,
        appBar: AppBar(
          backgroundColor: AdminColors.background,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AdminColors.textPrimary),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Student Registration',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AdminColors.textPrimary,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Complete profile according to Auth API',
                style: TextStyle(
                  fontSize: 12,
                  color: AdminColors.textSecondary,
                ),
              ),
            ],
          ),
          actions: [
            Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AdminColors.primaryLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'STEP 2 OF 2',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AdminColors.primaryDark,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
          toolbarHeight: 58,
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  children: [
                    // Avatar & Onboarding Notice
                    _buildAvatarCard(),
                    const SizedBox(height: 16),

                    // Section 1: Personal & Contact Information
                    _buildSectionHeader(
                      title: 'PERSONAL & CONTACT DETAILS',
                      subtitle: 'Basic identity matching API specifications',
                    ),
                    const SizedBox(height: 8),
                    _buildPersonalDetailsCard(),
                    const SizedBox(height: 18),

                    // Section 2: Academic & Emergency Information
                    _buildSectionHeader(
                      title: 'ACADEMIC & EMERGENCY DETAILS',
                      subtitle: 'Target study stream and guardian contact',
                    ),
                    const SizedBox(height: 8),
                    _buildAcademicDetailsCard(),
                    const SizedBox(height: 18),

                    // Section 3: Identity Verification (KYC Document)
                    _buildSectionHeader(
                      title: 'IDENTITY VERIFICATION (OPTIONAL)',
                      subtitle:
                          'College ID or Government ID proof for seat pass',
                    ),
                    const SizedBox(height: 8),
                    _buildDocumentVerificationCard(),
                    const SizedBox(height: 18),

                    // Terms Checkbox
                    _buildTermsCheckbox(),
                    const SizedBox(height: 20),

                    // Submit Button
                    _buildSubmitButton(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // WIDGET BUILDERS
  // ===========================================================================

  Widget _buildSectionHeader({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              color: AdminColors.textSecondary,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
              color: AdminColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminColors.border, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: AdminColors.primaryLight,
                child: Icon(
                  _selectedPhotoName == null
                      ? Icons.person_outline_rounded
                      : Icons.check_circle_rounded,
                  size: 38,
                  color: AdminColors.primary,
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: _pickProfilePhoto,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: AdminColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Student Avatar Photo',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AdminColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Recommended for library desk identification pass. JPG/PNG, max 5MB.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AdminColors.textSecondary,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _pickProfilePhoto,
                  icon: const Icon(Icons.add_a_photo_outlined, size: 15),
                  label: Text(
                    _selectedPhotoName == null
                        ? 'Upload Photo'
                        : 'Change Photo',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    foregroundColor: AdminColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalDetailsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminColors.border, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Full Name
          _buildFormField(
            label: 'Full Legal Name *',
            hint: 'e.g. Aditya Sharma',
            icon: Icons.person_outline_rounded,
            controller: _nameController,
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Please enter your full legal name';
              }
              if (val.trim().length < 3) {
                return 'Name must be at least 3 characters long';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Verified Mobile Number
          const Text(
            'Registered Mobile Number (Verified via OTP) *',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AdminColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AdminColors.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.phone_android_rounded,
                  size: 18,
                  color: AdminColors.textSecondary,
                ),
                const SizedBox(width: 10),
                Text(
                  '+91 ${_phoneController.text}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AdminColors.textPrimary,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AdminColors.successLight,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 13,
                        color: AdminColors.success,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'VERIFIED',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: AdminColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // WhatsApp Number with "Same as mobile" toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'WhatsApp Number *',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AdminColors.textSecondary,
                ),
              ),
              InkWell(
                onTap: () => _onSameAsMobileToggled(!_sameAsMobile),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: Checkbox(
                          value: _sameAsMobile,
                          onChanged: _onSameAsMobileToggled,
                          activeColor: AdminColors.primary,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Same as mobile',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AdminColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _whatsappController,
            enabled: !_sameAsMobile,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AdminColors.textPrimary,
            ),
            decoration: InputDecoration(
              prefixIcon: const Icon(
                Icons.chat_bubble_outline_rounded,
                size: 18,
                color: AdminColors.success,
              ),
              prefixText: '+91 ',
              prefixStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AdminColors.textPrimary,
              ),
              hintText: '10-digit WhatsApp number',
              hintStyle: const TextStyle(
                fontSize: 13,
                color: AdminColors.textSecondary,
              ),
              filled: true,
              fillColor: _sameAsMobile ? const Color(0xFFF9FAFB) : Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AdminColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AdminColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AdminColors.primary,
                  width: 1.6,
                ),
              ),
            ),
            validator: (val) {
              if (val == null || val.trim().length != 10) {
                return 'Please enter a valid 10-digit WhatsApp number';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Email Address
          _buildFormField(
            label: 'Email Address *',
            hint: 'e.g. aditya.sharma@student.edu',
            icon: Icons.alternate_email_rounded,
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Please enter your email address';
              }
              if (!RegExp(
                r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
              ).hasMatch(val.trim())) {
                return 'Please enter a valid email format';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Gender Selection
          const Text(
            'Gender *',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AdminColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildGenderChip('male', 'Male', Icons.male_rounded),
              const SizedBox(width: 10),
              _buildGenderChip('female', 'Female', Icons.female_rounded),
              const SizedBox(width: 10),
              _buildGenderChip('other', 'Other', Icons.transgender_rounded),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGenderChip(String value, String label, IconData icon) {
    final isSelected = _selectedGender == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedGender = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AdminColors.primaryLight : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AdminColors.primary : AdminColors.border,
              width: isSelected ? 1.6 : 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected
                    ? AdminColors.primary
                    : AdminColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected
                      ? AdminColors.primaryDark
                      : AdminColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAcademicDetailsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminColors.border, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Course / Exam Preparation
          _buildFormField(
            label: 'Course / Target Exam *',
            hint: 'e.g. Civil Services / UPSC, NEET, CA',
            icon: Icons.school_outlined,
            controller: _courseController,
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Please specify your preparation stream or course';
              }
              return null;
            },
          ),
          const SizedBox(height: 10),

          // Quick Suggestion Chips
          const Text(
            'Quick select stream:',
            style: TextStyle(fontSize: 11, color: AdminColors.textSecondary),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _courseSuggestions.map((suggestion) {
              final isChosen = _courseController.text.trim() == suggestion;
              return InkWell(
                onTap: () {
                  setState(() {
                    _courseController.text = suggestion;
                  });
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isChosen
                        ? AdminColors.primary
                        : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    suggestion,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isChosen ? FontWeight.w800 : FontWeight.w600,
                      color: isChosen ? Colors.white : AdminColors.textPrimary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // Emergency Contact
          _buildFormField(
            label: 'Emergency Contact (Parent / Guardian) *',
            hint: '10-digit emergency contact phone',
            icon: Icons.contact_phone_outlined,
            controller: _emergencyController,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            validator: (val) {
              if (val == null || val.trim().length != 10) {
                return 'Please enter a 10-digit emergency phone number';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentVerificationCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminColors.border, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Document Type:',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AdminColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),

          // Document Type Selector
          Row(
            children: [
              Expanded(
                child: _buildDocTypeOption(
                  value: 'idProof',
                  title: 'Govt ID Proof',
                  subtitle: 'Aadhaar, Voter ID, PAN',
                  icon: Icons.badge_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildDocTypeOption(
                  value: 'collegeId',
                  title: 'College / Uni ID',
                  subtitle: 'Student ID card',
                  icon: Icons.card_membership_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // File Upload Box
          InkWell(
            onTap: _pickDocumentFile,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: _selectedDocumentName != null
                    ? const Color(0xFFF0FDF4)
                    : const Color(0xFFFAFAFE),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _selectedDocumentName != null
                      ? AdminColors.success
                      : AdminColors.border,
                  style: BorderStyle.solid,
                ),
              ),
              child: _selectedDocumentName != null
                  ? Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AdminColors.successLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.check_circle_rounded,
                            color: AdminColors.success,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _selectedDocumentName!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AdminColors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_selectedDocumentSize ?? ""} • Ready to upload',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AdminColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            setState(() {
                              _selectedDocumentName = null;
                              _selectedDocumentSize = null;
                            });
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: Colors.redAccent,
                          ),
                          tooltip: 'Remove',
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: const BoxDecoration(
                            color: AdminColors.primaryLight,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.cloud_upload_outlined,
                            size: 24,
                            color: AdminColors.primary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Upload Scanned Document (Optional)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AdminColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Supports PDF, JPG, PNG (Max file size 10MB)',
                          style: TextStyle(
                            fontSize: 11,
                            color: AdminColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocTypeOption({
    required String value,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final isSelected = _selectedDocumentType == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedDocumentType = value),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AdminColors.primaryLight : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AdminColors.primary : AdminColors.border,
            width: isSelected ? 1.6 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected
                  ? AdminColors.primary
                  : AdminColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: isSelected
                          ? AdminColors.primaryDark
                          : AdminColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AdminColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTermsCheckbox() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: Checkbox(
              value: _termsAccepted,
              onChanged: (val) => setState(() => _termsAccepted = val ?? false),
              activeColor: AdminColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'I confirm that the details provided are accurate and agree to LIBWORK Terms of Service, Noise Code & Safety Rules.',
              style: TextStyle(
                fontSize: 11.5,
                color: AdminColors.textSecondary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _submitRegistration,
        style: ElevatedButton.styleFrom(
          backgroundColor: AdminColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AdminColors.primary.withValues(alpha: 0.6),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _isSubmitting
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Complete Registration',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, size: 18),
                ],
              ),
      ),
    );
  }

  Widget _buildFormField({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AdminColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AdminColors.textPrimary,
          ),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 18, color: AdminColors.primary),
            hintText: hint,
            hintStyle: const TextStyle(
              fontSize: 13,
              color: AdminColors.textSecondary,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 13,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AdminColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AdminColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AdminColors.primary,
                width: 1.6,
              ),
            ),
          ),
          validator: validator,
        ),
      ],
    );
  }
}
