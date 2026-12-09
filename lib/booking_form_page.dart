import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'hotel_map_page.dart';
import 'room_list_page.dart';
import 'room_type.dart';
import 'validators.dart';

class BookingFormPage extends StatefulWidget {
  const BookingFormPage({super.key, this.enableCloud = true});

  final bool enableCloud;

  @override
  State<BookingFormPage> createState() => BookingFormPageState();
}

class BookingFormPageState extends State<BookingFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _aiQuestionController = TextEditingController();

  DateTime? _checkIn;
  double _guests = 2;
  RoomPreference _room = RoomPreference.double;
  bool _breakfast = false;
  bool _accepted = false;
  String? _dateError;
  String? _policyError;

  String? _aiAnswer;
  bool _aiLoading = false;

  int get _estimatedRate {
    final base = switch (_room) {
      RoomPreference.single => 120,
      RoomPreference.double => 180,
      RoomPreference.family => 260,
    };
    return base + (_breakfast ? 25 * _guests.round() : 0);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _aiQuestionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _checkIn ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (!mounted || picked == null) return;
    setState(() {
      _checkIn = picked;
      _dateError = null;
    });
  }

  Future<void> _askGemini() async {
    final question = _aiQuestionController.text.trim();
    if (question.isEmpty) return;

    setState(() {
      _aiLoading = true;
      _aiAnswer = null;
    });

    try {
      final model = FirebaseAI.googleAI().generativeModel(
        model: 'gemini-3.5-flash-lite',
      );
      final response = await model
          .generateContent([
            Content.text(
              'You are a helpful hotel concierge for a hotel in Kuching/Kota Samarahan, Sarawak '
              'with Single Room (RM 120/night), Double Room (RM 180/night), and Family Room (RM 260/night), '
              'plus optional breakfast at RM 25/guest. Answer briefly in 2-3 sentences: $question',
            ),
          ])
          .timeout(const Duration(seconds: 20));
      if (!mounted) return;
      setState(() {
        _aiAnswer = response.text ?? 'No response received from Gemini.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _aiAnswer = 'AI error: $e';
      });
    } finally {
      if (mounted) setState(() => _aiLoading = false);
    }
  }

  Future<void> _submit() async {
    final formIsValid = _formKey.currentState!.validate();
    final dateError = validateCheckIn(_checkIn);
    final policyError = validateAgreement(_accepted);
    setState(() {
      _dateError = dateError;
      _policyError = policyError;
    });
    if (!formIsValid || dateError != null || policyError != null) return;

    final guest = _nameController.text.trim();
    final checkInText = MaterialLocalizations.of(context)
        .formatShortDate(_checkIn!);

    if (widget.enableCloud && Firebase.apps.isNotEmpty) {
      await FirebaseFirestore.instance.collection('reservations').add({
        'guestName': guest,
        'phone': _phoneController.text.trim(),
        'checkIn': checkInText,
        'guests': _guests.round(),
        'roomType': _room.name,
        'breakfast': _breakfast,
        'estimatedRate': _estimatedRate,
        'userEmail': FirebaseAuth.instance.currentUser?.email ?? 'guest',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFFEC4899),
        content: Text('Booking saved for $guest'),
      ),
    );
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => RoomListPage(
          preferred: _room,
          guests: _guests.round(),
          checkIn: checkInText,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final errorStyle = TextStyle(
      color: colorScheme.error,
      fontSize: 12,
      fontWeight: FontWeight.bold,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Reservation App')),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Container(
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFFBEB), Color(0xFFFCE7F3), Color(0xFFECFEFF)],
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(
                      color: const Color(0xFFF472B6),
                      width: 3,
                    ),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFFFBCFE8),
                        offset: Offset(4, 4),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Room Booking',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFDB2777),
                          fontFamily: 'Comic Sans MS',
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Let\'s build a comfy stay for you!',
                        style: TextStyle(
                          color: Colors.pink.shade400,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Card(
                  color: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                    side: const BorderSide(color: Color(0xFFF472B6), width: 2),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Guest name',
                            prefixIcon: Icon(
                              Icons.star,
                              color: Colors.pinkAccent,
                            ),
                          ),
                          validator: validateName,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Phone number',
                            prefixIcon: Icon(
                              Icons.favorite,
                              color: Colors.pinkAccent,
                            ),
                          ),
                          validator: validatePhone,
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(
                            Icons.calendar_today,
                            color: Colors.pink,
                          ),
                          label: Text(
                            _checkIn == null
                                ? 'Choose check-in date'
                                : MaterialLocalizations.of(context)
                                      .formatShortDate(_checkIn!),
                            style: const TextStyle(
                              color: Colors.pink,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                              color: Color(0xFFF472B6),
                              width: 2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                        if (_dateError != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6, left: 12),
                            child: Text(_dateError!, style: errorStyle),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _breakfast ? const Color(0xFFFFF1F2) : Colors.white,
                    border: Border.all(
                      color: _breakfast
                          ? const Color(0xFFEC4899)
                          : const Color(0xFFF472B6),
                      width: _breakfast ? 3 : 2,
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Guests: ${_guests.round()}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: Color(0xFFDB2777),
                            ),
                          ),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            child: Chip(
                              key: ValueKey<int>(_estimatedRate),
                              backgroundColor: const Color(0xFFFBCFE8),
                              side: BorderSide.none,
                              label: Text(
                                'RM $_estimatedRate / night',
                                style: const TextStyle(
                                  color: Color(0xFFBE185D),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: _guests,
                        min: 1,
                        max: 6,
                        divisions: 5,
                        activeColor: const Color(0xFFEC4899),
                        inactiveColor: const Color(0xFFFCE7F3),
                        onChanged: (double value) =>
                            setState(() => _guests = value),
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<RoomPreference>(
                        style: SegmentedButton.styleFrom(
                          selectedBackgroundColor: const Color(0xFFF472B6),
                          selectedForegroundColor: Colors.white,
                        ),
                        segments: const [
                          ButtonSegment(
                            value: RoomPreference.single,
                            label: Text('Single'),
                          ),
                          ButtonSegment(
                            value: RoomPreference.double,
                            label: Text('Double'),
                          ),
                          ButtonSegment(
                            value: RoomPreference.family,
                            label: Text('Family'),
                          ),
                        ],
                        selected: {_room},
                        onSelectionChanged: (Set<RoomPreference> next) =>
                            setState(() => _room = next.first),
                      ),
                      const SizedBox(height: 10),
                      Material(
                        color: Colors.transparent,
                        child: SwitchListTile(
                          title: const Text(
                            'Include breakfast',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFDB2777),
                            ),
                          ),
                          activeThumbColor: const Color(0xFFEC4899),
                          value: _breakfast,
                          onChanged: (bool value) =>
                              setState(() => _breakfast = value),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                CheckboxListTile(
                  title: const Text(
                    'I accept the hotel policy',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFDB2777),
                    ),
                  ),
                  value: _accepted,
                  activeColor: const Color(0xFFEC4899),
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (bool? value) {
                    setState(() {
                      _accepted = value ?? false;
                      _policyError = null;
                    });
                  },
                ),
                if (_policyError != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Text(_policyError!, style: errorStyle),
                  ),
                const SizedBox(height: 16),
                FilledButton(onPressed: _submit, child: const Text('Reserve')),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            HotelMapPage(enableCloud: widget.enableCloud),
                      ),
                    );
                  },
                  icon: const Icon(Icons.map, color: Color(0xFFDB2777)),
                  label: const Text(
                    'View Hotel Map & GPS',
                    style: TextStyle(
                      color: Color(0xFFDB2777),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFF472B6), width: 2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  color: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                    side: const BorderSide(color: Color(0xFF67E8F9), width: 2),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Ask Hotel AI (Gemini)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0891B2),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _aiQuestionController,
                          decoration: const InputDecoration(
                            labelText: 'Ask about rooms or stay tips',
                            prefixIcon: Icon(
                              Icons.auto_awesome,
                              color: Color(0xFF0891B2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _aiLoading ? null : _askGemini,
                          icon: const Icon(
                            Icons.send,
                            color: Color(0xFF0891B2),
                          ),
                          label: Text(
                            _aiLoading ? 'Thinking...' : 'Ask Gemini',
                            style: const TextStyle(
                              color: Color(0xFF0891B2),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (_aiAnswer != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFECFEFF),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              _aiAnswer!,
                              style: const TextStyle(
                                color: Colors.black87,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ],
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
