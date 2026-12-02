import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const _green     = Color(0xFF00652E);
const _darkGreen = Color(0xFF004D26);

// ── Country model ─────────────────────────────────────────────────────────────
class KCountry {
  final String flag;
  final String name;
  final String dialCode;
  final String hint;
  final int minDigits;
  final int maxDigits;
  final String isoCode; // ISO 3166-1 alpha-2 for phone_numbers_parser

  const KCountry({
    required this.flag,
    required this.name,
    required this.dialCode,
    required this.hint,
    required this.minDigits,
    required this.maxDigits,
    required this.isoCode,
  });
}

const kCountries = [
  KCountry(flag:'🇪🇹', name:'Ethiopia',     dialCode:'+251', hint:'9XX XXX XXX',  minDigits:9,  maxDigits:9,  isoCode:'ET'),
  KCountry(flag:'🇪🇷', name:'Eritrea',      dialCode:'+291', hint:'7XX XXX XX',   minDigits:7,  maxDigits:8,  isoCode:'ER'),
  KCountry(flag:'🇰🇪', name:'Kenya',        dialCode:'+254', hint:'7XX XXX XXX',  minDigits:9,  maxDigits:9,  isoCode:'KE'),
  KCountry(flag:'🇸🇴', name:'Somalia',      dialCode:'+252', hint:'6XX XXX XXX',  minDigits:8,  maxDigits:9,  isoCode:'SO'),
  KCountry(flag:'🇸🇩', name:'Sudan',        dialCode:'+249', hint:'9XX XXX XXXX', minDigits:9,  maxDigits:10, isoCode:'SD'),
  KCountry(flag:'🇸🇸', name:'South Sudan',  dialCode:'+211', hint:'9XX XXX XXX',  minDigits:9,  maxDigits:9,  isoCode:'SS'),
  KCountry(flag:'🇩🇯', name:'Djibouti',     dialCode:'+253', hint:'77 XX XX XX',  minDigits:8,  maxDigits:8,  isoCode:'DJ'),
  KCountry(flag:'🇺🇬', name:'Uganda',       dialCode:'+256', hint:'7XX XXX XXX',  minDigits:9,  maxDigits:9,  isoCode:'UG'),
  KCountry(flag:'🇷🇼', name:'Rwanda',       dialCode:'+250', hint:'7XX XXX XXX',  minDigits:9,  maxDigits:9,  isoCode:'RW'),
  KCountry(flag:'🇹🇿', name:'Tanzania',     dialCode:'+255', hint:'7XX XXX XXX',  minDigits:9,  maxDigits:9,  isoCode:'TZ'),
  KCountry(flag:'🇸🇦', name:'Saudi Arabia', dialCode:'+966', hint:'5X XXX XXXX',  minDigits:9,  maxDigits:9,  isoCode:'SA'),
  KCountry(flag:'🇦🇪', name:'UAE',          dialCode:'+971', hint:'5X XXX XXXX',  minDigits:9,  maxDigits:9,  isoCode:'AE'),
  KCountry(flag:'🇺🇸', name:'USA',          dialCode:'+1',   hint:'XXX XXX XXXX', minDigits:10, maxDigits:10, isoCode:'US'),
  KCountry(flag:'🇬🇧', name:'UK',           dialCode:'+44',  hint:'7XXX XXXXXX',  minDigits:10, maxDigits:10, isoCode:'GB'),
  KCountry(flag:'🇩🇪', name:'Germany',      dialCode:'+49',  hint:'1XX XXXXXXX',  minDigits:10, maxDigits:11, isoCode:'DE'),
  KCountry(flag:'🇫🇷', name:'France',       dialCode:'+33',  hint:'6X XX XX XX',  minDigits:9,  maxDigits:9,  isoCode:'FR'),
  KCountry(flag:'🇨🇦', name:'Canada',       dialCode:'+1',   hint:'XXX XXX XXXX', minDigits:10, maxDigits:10, isoCode:'CA'),
  KCountry(flag:'🇦🇺', name:'Australia',    dialCode:'+61',  hint:'4XX XXX XXX',  minDigits:9,  maxDigits:9,  isoCode:'AU'),
  KCountry(flag:'🇮🇳', name:'India',        dialCode:'+91',  hint:'XXXXX XXXXX',  minDigits:10, maxDigits:10, isoCode:'IN'),
];

// ── Country Picker Sheet ──────────────────────────────────────────────────────
class CountryPickerSheet extends StatefulWidget {
  const CountryPickerSheet({super.key, required this.selected});
  final KCountry selected;

  @override
  State<CountryPickerSheet> createState() => _CountryPickerSheetState();
}

class _CountryPickerSheetState extends State<CountryPickerSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final list = kCountries
        .where((c) =>
            c.name.toLowerCase().contains(_q.toLowerCase()) ||
            c.dialCode.contains(_q))
        .toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder: (_, ctrl) => Column(
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.black12,
              borderRadius: BorderRadius.circular(4),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 12, 0),
            child: Row(
              children: [
                Text(
                  'Select country',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    color: _darkGreen,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded,
                      color: Colors.black54),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),

          // Search
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: TextField(
              onChanged: (v) => setState(() => _q = v),
              style: GoogleFonts.poppins(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search country or dial code',
                hintStyle: GoogleFonts.poppins(
                    color: Colors.black38, fontSize: 14),
                prefixIcon: const Icon(Icons.search_rounded,
                    color: Colors.black38),
                filled: true,
                fillColor: const Color(0xFFF5F5F5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),

          // List
          Expanded(
            child: ListView.builder(
              controller: ctrl,
              itemCount: list.length,
              itemBuilder: (_, i) {
                final c   = list[i];
                final sel = c.dialCode == widget.selected.dialCode &&
                            c.name     == widget.selected.name;
                return InkWell(
                  onTap: () => Navigator.pop(context, c),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 14),
                    color: sel
                        ? _green.withValues(alpha: 0.06)
                        : Colors.transparent,
                    child: Row(
                      children: [
                        Text(c.flag,
                            style: const TextStyle(fontSize: 24)),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            c.name,
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: sel
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: sel ? _green : const Color(0xFF0D0D0D),
                            ),
                          ),
                        ),
                        Text(
                          c.dialCode,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: sel ? _green : Colors.black45,
                          ),
                        ),
                        if (sel) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.check_rounded,
                              size: 18, color: _green),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
