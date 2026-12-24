// World data: countries, their banks and mobile wallets, currencies.
// These lists are a convenience, not an official registry: they are not exhaustive and can be outdated.
// Every picker also offers "Other" and a free-text account name.

class Bank {
  final String key, ar, en;
  const Bank(this.key, this.ar, this.en);
}

class Country {
  final String code, ar, en, cur;
  final List<Bank> banks, wallets;
  const Country(this.code, this.ar, this.en, this.cur, this.banks, this.wallets);
  String get flag => code == 'XX' ? '🌍' : String.fromCharCodes(code.codeUnits.map((c) => 0x1F1E6 + c - 0x41));
}

class Cur {
  final String code, ar, en, sym;
  final int dec; // decimals shown
  final double rate; // approximate default: units per 1 USD (editable / updatable in Settings)
  const Cur(this.code, this.ar, this.en, this.sym, this.dec, this.rate);
}

const kCurList = <Cur>[
  Cur('USD', 'دولار أمريكي', 'US dollar', '\$', 2, 1.0),
  Cur('EUR', 'يورو', 'Euro', '€', 2, 0.86),
  Cur('GBP', 'جنيه إسترليني', 'Pound sterling', '£', 2, 0.75),
  Cur('SAR', 'ريال سعودي', 'Saudi riyal', 'ر.س', 2, 3.75),
  Cur('AED', 'درهم إماراتي', 'UAE dirham', 'د.إ', 2, 3.6725),
  Cur('KWD', 'دينار كويتي', 'Kuwaiti dinar', 'د.ك', 3, 0.307),
  Cur('QAR', 'ريال قطري', 'Qatari riyal', 'ر.ق', 2, 3.64),
  Cur('BHD', 'دينار بحريني', 'Bahraini dinar', 'د.ب', 3, 0.376),
  Cur('OMR', 'ريال عماني', 'Omani rial', 'ر.ع', 3, 0.3845),
  Cur('JOD', 'دينار أردني', 'Jordanian dinar', 'د.أ', 3, 0.709),
  Cur('EGP', 'جنيه مصري', 'Egyptian pound', 'ج.م', 2, 47.5),
  Cur('YER', 'ريال يمني', 'Yemeni rial', 'ر.ي', 0, 1600.0),
  Cur('IQD', 'دينار عراقي', 'Iraqi dinar', 'د.ع', 0, 1310.0),
  Cur('SYP', 'ليرة سورية', 'Syrian pound', 'ل.س', 0, 11000.0),
  Cur('LBP', 'ليرة لبنانية', 'Lebanese pound', 'ل.ل', 0, 89500.0),
  Cur('SDG', 'جنيه سوداني', 'Sudanese pound', 'ج.س', 2, 600.0),
  Cur('LYD', 'دينار ليبي', 'Libyan dinar', 'د.ل', 3, 5.4),
  Cur('MAD', 'درهم مغربي', 'Moroccan dirham', 'د.م', 2, 9.2),
  Cur('DZD', 'دينار جزائري', 'Algerian dinar', 'د.ج', 2, 130.0),
  Cur('TND', 'دينار تونسي', 'Tunisian dinar', 'د.ت', 3, 2.95),
  Cur('ILS', 'شيكل', 'Israeli shekel', '₪', 2, 3.3),
  Cur('TRY', 'ليرة تركية', 'Turkish lira', '₺', 2, 42.0),
  Cur('PKR', 'روبية باكستانية', 'Pakistani rupee', 'Rs', 2, 281.0),
  Cur('INR', 'روبية هندية', 'Indian rupee', '₹', 2, 88.0),
];

/// Always offered, in every country, right after the local currency.
const kIntl = ['USD', 'EUR', 'GBP', 'SAR', 'AED'];

final Map<String, Cur> _curMap = {for (final c in kCurList) c.code: c};
Cur? curInfo(String code) => _curMap[code];
List<String> get kCurrencies => [for (final c in kCurList) c.code];

const kGenericBanks = <Bank>[
  Bank('exch', '💱 شركة صرافة / تحويلات', '💱 Exchange & remittance company'),
  Bank('wallet', '📱 محفظة إلكترونية (أخرى)', '📱 Mobile wallet (other)'),
  Bank('cash', '💵 نقداً (بدون بنك)', '💵 Cash (no bank)'),
  Bank('other', 'أخرى', 'Other'),
];

const kCountries = <Country>[
  Country('YE', 'اليمن', 'Yemen', 'YER', [
    Bank('ykb', 'بنك اليمن والكويت للتجارة والاستثمار', 'Yemen Kuwait Bank for Trade & Investment'),
    Bank('tib', 'بنك التضامن الإسلامي الدولي', 'Tadhamon International Islamic Bank'),
    Bank('nby', 'البنك الأهلي اليمني', 'National Bank of Yemen'),
    Bank('iby', 'البنك الدولي اليمني', 'International Bank of Yemen'),
    Bank('ycb', 'البنك التجاري اليمني', 'Yemen Commercial Bank'),
    Bank('saba', 'بنك سبأ الإسلامي', 'Saba Islamic Bank'),
    Bank('shamil', 'بنك شامل اليمن والبحرين', 'Shamil Bank of Yemen & Bahrain'),
    Bank('amal', 'بنك الأمل للتمويل الأصغر', 'Al-Amal Microfinance Bank'),
    Bank('kuraimi', 'بنك الكريمي الإسلامي للتمويل الأصغر', 'Al-Kuraimi Islamic Microfinance Bank'),
    Bank('qutaibi', 'بنك القطيبي الإسلامي للتمويل الأصغر', 'Al-Qutaibi Islamic Microfinance Bank'),
    Bank('ybrd', 'بنك اليمن للإنشاء والتعمير', 'Yemen Bank for Reconstruction & Development'),
    Bank('cac', 'بنك التسليف التعاوني والزراعي (كاك بنك)', 'Cooperative & Agricultural Credit Bank (CAC Bank)'),
    Bank('ibyf', 'البنك الإسلامي اليمني للتمويل والاستثمار', 'Islamic Bank of Yemen for Finance & Investment'),
    Bank('arab', 'البنك العربي – فرع اليمن', 'Arab Bank – Yemen Branch'),
    Bank('ygb', 'بنك اليمن والخليج', 'Yemen Gulf Bank'),
    Bank('cby', 'البنك المركزي اليمني', 'Central Bank of Yemen'),
  ], [
    Bank('ye_onecash', 'ون كاش (ONE Cash)', 'ONE Cash'),
    Bank('ye_jawali', 'جوالي (Jawali)', 'Jawali (WeCash)'),
    Bank('ye_cash', 'كاش (Cash)', 'Cash Wallet'),
    Bank('ye_floosak', 'فلوسك (Floosak)', 'Floosak'),
    Bank('ye_jaib', 'جيب (Jaib)', 'Jaib'),
    Bank('ye_sabacash', 'سبأ كاش (Saba Cash)', 'Saba Cash'),
    Bank('ye_yemenwallet', 'محفظة اليمن (Yemen Wallet)', 'Yemen Wallet'),
    Bank('ye_mobilemoney', 'موبايل موني (يمن موبايل)', 'Mobile Money (Yemen Mobile)'),
    Bank('ye_almutakamila', 'المتكاملة', 'Almutakamila'),
  ]),
  Country('SA', 'المملكة العربية السعودية', 'Saudi Arabia', 'SAR', [
    Bank('sa_rajhi', 'مصرف الراجحي', 'Al Rajhi Bank'),
    Bank('sa_snb', 'البنك الأهلي السعودي (SNB)', 'Saudi National Bank (SNB)'),
    Bank('sa_riyad', 'بنك الرياض', 'Riyad Bank'),
    Bank('sa_sab', 'البنك السعودي الأول (ساب)', 'Saudi Awwal Bank (SAB)'),
    Bank('sa_bsf', 'البنك السعودي الفرنسي', 'Banque Saudi Fransi'),
    Bank('sa_alinma', 'مصرف الإنماء', 'Alinma Bank'),
    Bank('sa_jazira', 'بنك الجزيرة', 'Bank AlJazira'),
    Bank('sa_anb', 'البنك العربي الوطني', 'Arab National Bank'),
    Bank('sa_sib', 'البنك السعودي للاستثمار', 'Saudi Investment Bank'),
    Bank('sa_bilad', 'بنك البلاد', 'Bank Albilad'),
    Bank('sa_stcbank', 'بنك stc', 'stc bank'),
  ], [
    Bank('sa_stcpay', 'stc pay', 'stc pay'),
    Bank('sa_urpay', 'يور باي (urpay)', 'urpay'),
    Bank('sa_mobilypay', 'موبايلي باي', 'Mobily Pay'),
    Bank('sa_barq', 'برق (Barq)', 'Barq'),
  ]),
  Country('AE', 'الإمارات العربية المتحدة', 'United Arab Emirates', 'AED', [
    Bank('ae_enbd', 'بنك الإمارات دبي الوطني', 'Emirates NBD'),
    Bank('ae_fab', 'بنك أبوظبي الأول (FAB)', 'First Abu Dhabi Bank (FAB)'),
    Bank('ae_adcb', 'بنك أبوظبي التجاري (ADCB)', 'Abu Dhabi Commercial Bank (ADCB)'),
    Bank('ae_dib', 'بنك دبي الإسلامي', 'Dubai Islamic Bank'),
    Bank('ae_mashreq', 'بنك المشرق', 'Mashreq Bank'),
    Bank('ae_eib', 'مصرف الإمارات الإسلامي', 'Emirates Islamic'),
    Bank('ae_adib', 'مصرف أبوظبي الإسلامي (ADIB)', 'Abu Dhabi Islamic Bank (ADIB)'),
    Bank('ae_rak', 'راك بنك', 'RAKBANK'),
    Bank('ae_cbd', 'بنك دبي التجاري', 'Commercial Bank of Dubai'),
    Bank('ae_sib', 'مصرف الشارقة الإسلامي', 'Sharjah Islamic Bank'),
  ], [
    Bank('ae_careem', 'كريم باي (Careem Pay)', 'Careem Pay'),
    Bank('ae_beam', 'بيم (Beam Wallet)', 'Beam Wallet'),
    Bank('ae_payit', 'بايت (Payit)', 'Payit'),
    Bank('ae_botim', 'بوتيم موني (Botim Money)', 'Botim Money'),
  ]),
  Country('EG', 'مصر', 'Egypt', 'EGP', [
    Bank('eg_nbe', 'البنك الأهلي المصري', 'National Bank of Egypt'),
    Bank('eg_misr', 'بنك مصر', 'Banque Misr'),
    Bank('eg_cib', 'البنك التجاري الدولي (CIB)', 'Commercial International Bank (CIB)'),
    Bank('eg_caire', 'بنك القاهرة', 'Banque du Caire'),
    Bank('eg_alex', 'بنك الإسكندرية', 'Bank of Alexandria'),
    Bank('eg_faisal', 'بنك فيصل الإسلامي المصري', 'Faisal Islamic Bank of Egypt'),
    Bank('eg_hdb', 'بنك التعمير والإسكان', 'Housing & Development Bank'),
    Bank('eg_aaib', 'البنك العربي الأفريقي الدولي', 'Arab African International Bank'),
    Bank('eg_qnb', 'بنك QNB الأهلي', 'QNB Egypt'),
    Bank('eg_adib', 'مصرف أبوظبي الإسلامي – مصر', 'Abu Dhabi Islamic Bank – Egypt'),
  ], [
    Bank('eg_vcash', 'فودافون كاش', 'Vodafone Cash'),
    Bank('eg_ocash', 'أورنج كاش', 'Orange Cash'),
    Bank('eg_emoney', 'اتصالات كاش (e& money)', 'e& money (Etisalat Cash)'),
    Bank('eg_wepay', 'وي باي (WE Pay)', 'WE Pay'),
    Bank('eg_fawry', 'فوري', 'Fawry'),
    Bank('eg_instapay', 'إنستاباي (InstaPay)', 'InstaPay'),
  ]),
  Country('JO', 'الأردن', 'Jordan', 'JOD', [
    Bank('jo_arab', 'البنك العربي', 'Arab Bank'),
    Bank('jo_housing', 'بنك الإسكان للتجارة والتمويل', 'Housing Bank for Trade & Finance'),
    Bank('jo_jib', 'البنك الإسلامي الأردني', 'Jordan Islamic Bank'),
    Bank('jo_boj', 'بنك الأردن', 'Bank of Jordan'),
    Bank('jo_cab', 'بنك القاهرة عمان', 'Cairo Amman Bank'),
    Bank('jo_jkb', 'البنك الأردني الكويتي', 'Jordan Kuwait Bank'),
    Bank('jo_capital', 'بنك المال الأردني (Capital Bank)', 'Capital Bank'),
    Bank('jo_safwa', 'بنك صفوة الإسلامي', 'Safwa Islamic Bank'),
  ], [
    Bank('jo_zain', 'زين كاش', 'Zain Cash'),
    Bank('jo_orange', 'أورنج موني', 'Orange Money'),
    Bank('jo_dinarak', 'دينارك', 'Dinarak'),
    Bank('jo_cliq', 'كليك (CliQ)', 'CliQ'),
  ]),
  Country('KW', 'الكويت', 'Kuwait', 'KWD', [
    Bank('kw_nbk', 'بنك الكويت الوطني', 'National Bank of Kuwait'),
    Bank('kw_kfh', 'بيت التمويل الكويتي (بيتك)', 'Kuwait Finance House (KFH)'),
    Bank('kw_gulf', 'بنك الخليج', 'Gulf Bank'),
    Bank('kw_cbk', 'البنك التجاري الكويتي', 'Commercial Bank of Kuwait'),
    Bank('kw_burgan', 'بنك برقان', 'Burgan Bank'),
    Bank('kw_warba', 'بنك وربة', 'Warba Bank'),
    Bank('kw_boubyan', 'بنك بوبيان', 'Boubyan Bank'),
    Bank('kw_ahli', 'البنك الأهلي الكويتي', 'Al Ahli Bank of Kuwait'),
  ], []),
  Country('QA', 'قطر', 'Qatar', 'QAR', [
    Bank('qa_qnb', 'بنك قطر الوطني (QNB)', 'Qatar National Bank (QNB)'),
    Bank('qa_cbq', 'البنك التجاري', 'Commercial Bank'),
    Bank('qa_doha', 'بنك الدوحة', 'Doha Bank'),
    Bank('qa_qib', 'مصرف قطر الإسلامي', 'Qatar Islamic Bank'),
    Bank('qa_rayan', 'مصرف الريان', 'Masraf Al Rayan'),
    Bank('qa_dukhan', 'بنك دخان', 'Dukhan Bank'),
    Bank('qa_ahli', 'البنك الأهلي', 'Ahli Bank'),
    Bank('qa_qiib', 'بنك قطر الدولي الإسلامي', 'Qatar International Islamic Bank'),
  ], [
    Bank('qa_ooredoo', 'أوريدو موني', 'Ooredoo Money'),
  ]),
  Country('BH', 'البحرين', 'Bahrain', 'BHD', [
    Bank('bh_nbb', 'بنك البحرين الوطني', 'National Bank of Bahrain'),
    Bank('bh_bbk', 'بنك البحرين والكويت (BBK)', 'Bank of Bahrain and Kuwait (BBK)'),
    Bank('bh_bisb', 'بنك البحرين الإسلامي', 'Bahrain Islamic Bank'),
    Bank('bh_kfh', 'بيت التمويل الكويتي – البحرين', 'KFH Bahrain'),
    Bank('bh_salam', 'بنك السلام', 'Al Salam Bank'),
    Bank('bh_ithmaar', 'بنك إثمار', 'Ithmaar Bank'),
  ], [
    Bank('bh_benefitpay', 'بنفت باي (BenefitPay)', 'BenefitPay'),
  ]),
  Country('OM', 'عُمان', 'Oman', 'OMR', [
    Bank('om_muscat', 'بنك مسقط', 'Bank Muscat'),
    Bank('om_dhofar', 'بنك ظفار', 'Bank Dhofar'),
    Bank('om_nbo', 'البنك الوطني العُماني', 'National Bank of Oman'),
    Bank('om_sohar', 'بنك صحار الدولي', 'Sohar International'),
    Bank('om_ahli', 'البنك الأهلي (عُمان)', 'Ahli Bank Oman'),
    Bank('om_nizwa', 'بنك نزوى', 'Bank Nizwa'),
    Bank('om_oab', 'بنك عُمان العربي', 'Oman Arab Bank'),
    Bank('om_alizz', 'العز الإسلامي', 'Alizz Islamic Bank'),
  ], [
    Bank('om_thawani', 'ثواني (Thawani Pay)', 'Thawani Pay'),
  ]),
  Country('IQ', 'العراق', 'Iraq', 'IQD', [
    Bank('iq_rafidain', 'مصرف الرافدين', 'Rafidain Bank'),
    Bank('iq_rasheed', 'مصرف الرشيد', 'Al-Rasheed Bank'),
    Bank('iq_tbi', 'المصرف العراقي للتجارة (TBI)', 'Trade Bank of Iraq (TBI)'),
    Bank('iq_baghdad', 'مصرف بغداد', 'Bank of Baghdad'),
    Bank('iq_kib', 'المصرف الدولي الكردستاني', 'Kurdistan International Bank'),
    Bank('iq_cihan', 'مصرف جيهان', 'Cihan Bank'),
    Bank('iq_ashur', 'مصرف آشور الدولي', 'Ashur International Bank'),
  ], [
    Bank('iq_zain', 'زين كاش', 'ZainCash'),
    Bank('iq_fastpay', 'فاست باي (FastPay)', 'FastPay'),
    Bank('iq_qi', 'كي كارد (Qi Card)', 'Qi Card'),
    Bank('iq_superqi', 'سوبر كي (Super Qi)', 'Super Qi'),
  ]),
  Country('SY', 'سوريا', 'Syria', 'SYP', [
    Bank('sy_cbs', 'المصرف التجاري السوري', 'Commercial Bank of Syria'),
    Bank('sy_reb', 'المصرف العقاري', 'Real Estate Bank'),
    Bank('sy_pcb', 'مصرف التسليف الشعبي', 'Popular Credit Bank'),
    Bank('sy_acb', 'المصرف الزراعي التعاوني', 'Agricultural Cooperative Bank'),
    Bank('sy_ib', 'المصرف الصناعي', 'Industrial Bank'),
    Bank('sy_siib', 'بنك سورية الدولي الإسلامي', 'Syria International Islamic Bank'),
    Bank('sy_bemo', 'بنك بيمو السعودي الفرنسي', 'Bemo Saudi Fransi'),
  ], [
    Bank('sy_syriatel', 'سيرياتيل كاش', 'Syriatel Cash'),
    Bank('sy_mtn', 'إم تي إن كاش', 'MTN Cash'),
    Bank('sy_sham', 'شام كاش', 'Sham Cash'),
  ]),
  Country('LB', 'لبنان', 'Lebanon', 'LBP', [
    Bank('lb_audi', 'بنك عودة', 'Bank Audi'),
    Bank('lb_blom', 'بنك لبنان والمهجر (BLOM)', 'BLOM Bank'),
    Bank('lb_byblos', 'بنك بيبلوس', 'Byblos Bank'),
    Bank('lb_beirut', 'بنك بيروت', 'Bank of Beirut'),
    Bank('lb_fransa', 'فرنسبنك', 'Fransabank'),
    Bank('lb_sgbl', 'بنك سوسيتيه جنرال (SGBL)', 'SGBL'),
    Bank('lb_med', 'بنك المتوسط (Bank Med)', 'Bank Med'),
    Bank('lb_cl', 'كريدي ليبانيه', 'Crédit Libanais'),
  ], [
    Bank('lb_whish', 'ويش موني (Whish Money)', 'Whish Money'),
    Bank('lb_omt', 'أو إم تي (OMT Pay)', 'OMT Pay'),
  ]),
  Country('SD', 'السودان', 'Sudan', 'SDG', [
    Bank('sd_bok', 'بنك الخرطوم', 'Bank of Khartoum'),
    Bank('sd_faisal', 'بنك فيصل الإسلامي السوداني', 'Faisal Islamic Bank Sudan'),
    Bank('sd_onb', 'بنك أم درمان الوطني', 'Omdurman National Bank'),
    Bank('sd_salam', 'بنك السلام (السودان)', 'Al Salam Bank Sudan'),
    Bank('sd_sfb', 'البنك السوداني الفرنسي', 'Sudanese French Bank'),
    Bank('sd_abs', 'البنك الزراعي السوداني', 'Agricultural Bank of Sudan'),
  ], [
    Bank('sd_bankak', 'بنكك (Bankak)', 'Bankak'),
    Bank('sd_ocash', 'أوكاش (OCash)', 'OCash'),
    Bank('sd_cashi', 'كاشي (Cashi)', 'Cashi'),
    Bank('sd_fawry', 'فوري (السودان)', 'Fawry Sudan'),
  ]),
  Country('LY', 'ليبيا', 'Libya', 'LYD', [
    Bank('ly_jumhouria', 'مصرف الجمهورية', 'Jumhouria Bank'),
    Bank('ly_wahda', 'مصرف الوحدة', 'Wahda Bank'),
    Bank('ly_ncb', 'المصرف التجاري الوطني', 'National Commercial Bank'),
    Bank('ly_sahara', 'مصرف الصحارى', 'Sahara Bank'),
    Bank('ly_bcd', 'مصرف التجارة والتنمية', 'Bank of Commerce & Development'),
    Bank('ly_aman', 'مصرف الأمان', 'Aman Bank'),
  ], [
    Bank('ly_sadad', 'سداد (Sadad)', 'Sadad'),
    Bank('ly_mobicash', 'موبي كاش (Mobi Cash)', 'Mobi Cash'),
  ]),
  Country('MA', 'المغرب', 'Morocco', 'MAD', [
    Bank('ma_attijari', 'التجاري وفا بنك', 'Attijariwafa bank'),
    Bank('ma_bcp', 'البنك الشعبي (BCP)', 'Banque Populaire (BCP)'),
    Bank('ma_boa', 'بنك إفريقيا (Bank of Africa)', 'Bank of Africa'),
    Bank('ma_cih', 'القرض العقاري والسياحي (CIH)', 'CIH Bank'),
    Bank('ma_cam', 'القرض الفلاحي للمغرب', 'Crédit Agricole du Maroc'),
    Bank('ma_bmci', 'BMCI', 'BMCI'),
    Bank('ma_sg', 'سوسيتي جنرال المغرب', 'Société Générale Maroc'),
    Bank('ma_barid', 'البريد بنك (Al Barid Bank)', 'Al Barid Bank'),
    Bank('ma_umnia', 'أمنية بنك', 'Umnia Bank'),
  ], [
    Bank('ma_inwi', 'إنوي موني (inwi money)', 'inwi money'),
    Bank('ma_orange', 'أورنج موني', 'Orange Money'),
    Bank('ma_mwallet', 'إم والت (M-Wallet)', 'M-Wallet'),
    Bank('ma_baridcash', 'بريد كاش', 'Barid Cash'),
  ]),
  Country('DZ', 'الجزائر', 'Algeria', 'DZD', [
    Bank('dz_bna', 'البنك الوطني الجزائري (BNA)', 'Banque Nationale d\'Algérie (BNA)'),
    Bank('dz_bea', 'بنك الجزائر الخارجي (BEA)', 'Banque Extérieure d\'Algérie (BEA)'),
    Bank('dz_cpa', 'القرض الشعبي الجزائري (CPA)', 'Crédit Populaire d\'Algérie (CPA)'),
    Bank('dz_badr', 'بنك الفلاحة والتنمية الريفية (BADR)', 'BADR Bank'),
    Bank('dz_bdl', 'بنك التنمية المحلية (BDL)', 'Banque de Développement Local (BDL)'),
    Bank('dz_cnep', 'الصندوق الوطني للتوفير والاحتياط (CNEP)', 'CNEP-Banque'),
    Bank('dz_baraka', 'بنك البركة الجزائر', 'Al Baraka Bank Algeria'),
    Bank('dz_poste', 'بريد الجزائر (CCP)', 'Algérie Poste (CCP)'),
  ], [
    Bank('dz_baridimob', 'بريدي موب (BaridiMob)', 'BaridiMob'),
  ]),
  Country('TN', 'تونس', 'Tunisia', 'TND', [
    Bank('tn_biat', 'البنك العربي لتونس (BIAT)', 'BIAT'),
    Bank('tn_attijari', 'التجاري بنك تونس', 'Attijari Bank Tunisia'),
    Bank('tn_stb', 'الشركة التونسية للبنك (STB)', 'STB'),
    Bank('tn_bna', 'البنك الوطني الفلاحي', 'BNA Tunisia'),
    Bank('tn_amen', 'أمين بنك', 'Amen Bank'),
    Bank('tn_bt', 'بنك تونس', 'Banque de Tunisie'),
    Bank('tn_uib', 'الاتحاد الدولي للبنوك (UIB)', 'UIB'),
    Bank('tn_zitouna', 'بنك الزيتونة', 'Zitouna Bank'),
    Bank('tn_poste', 'البريد التونسي', 'La Poste Tunisienne'),
  ], [
    Bank('tn_d17', 'D17', 'D17'),
    Bank('tn_flouci', 'فلوسي (Flouci)', 'Flouci'),
  ]),
  Country('PS', 'فلسطين', 'Palestine', 'ILS', [
    Bank('ps_bop', 'بنك فلسطين', 'Bank of Palestine'),
    Bank('ps_arab', 'البنك العربي', 'Arab Bank'),
    Bank('ps_pib', 'البنك الإسلامي الفلسطيني', 'Palestine Islamic Bank'),
    Bank('ps_cab', 'بنك القاهرة عمان', 'Cairo Amman Bank'),
    Bank('ps_quds', 'بنك القدس', 'Quds Bank'),
    Bank('ps_safa', 'بنك الصفا', 'Safa Bank'),
  ], [
    Bank('ps_jawwal', 'جوال باي (Jawwal Pay)', 'Jawwal Pay'),
    Bank('ps_palpay', 'بال باي (PalPay)', 'PalPay'),
  ]),
  Country('TR', 'تركيا', 'Türkiye', 'TRY', [
    Bank('tr_ziraat', 'زراعات بنك', 'Ziraat Bankası'),
    Bank('tr_is', 'إش بنك', 'İş Bankası'),
    Bank('tr_garanti', 'غارانتي BBVA', 'Garanti BBVA'),
    Bank('tr_akbank', 'أك بنك', 'Akbank'),
    Bank('tr_yapikredi', 'يابي كريدي', 'Yapı Kredi'),
    Bank('tr_halk', 'خلق بنك', 'Halkbank'),
    Bank('tr_vakif', 'وقف بنك', 'VakıfBank'),
    Bank('tr_qnb', 'QNB فاينانس بنك', 'QNB Finansbank'),
    Bank('tr_deniz', 'دنيز بنك', 'DenizBank'),
    Bank('tr_kuveyt', 'كويت ترك', 'Kuveyt Türk'),
    Bank('tr_albaraka', 'البركة ترك', 'Albaraka Türk'),
  ], [
    Bank('tr_papara', 'بابارا (Papara)', 'Papara'),
    Bank('tr_tosla', 'توسلا (Tosla)', 'Tosla'),
    Bank('tr_paycell', 'بايسيل (Paycell)', 'Paycell'),
    Bank('tr_ininal', 'إينينال (Ininal)', 'Ininal'),
  ]),
  Country('PK', 'باكستان', 'Pakistan', 'PKR', [
    Bank('pk_hbl', 'بنك حبيب (HBL)', 'Habib Bank (HBL)'),
    Bank('pk_ubl', 'يونايتد بنك (UBL)', 'United Bank (UBL)'),
    Bank('pk_mcb', 'إم سي بي (MCB)', 'MCB Bank'),
    Bank('pk_allied', 'ألايد بنك', 'Allied Bank'),
    Bank('pk_alfalah', 'بنك الفلاح', 'Bank Alfalah'),
    Bank('pk_meezan', 'بنك الميزان', 'Meezan Bank'),
    Bank('pk_faysal', 'بنك فيصل', 'Faysal Bank'),
    Bank('pk_askari', 'بنك عسكري', 'Askari Bank'),
    Bank('pk_alhabib', 'بنك الحبيب', 'Bank Al Habib'),
  ], [
    Bank('pk_jazzcash', 'جاز كاش (JazzCash)', 'JazzCash'),
    Bank('pk_easypaisa', 'إيزي بيسا (Easypaisa)', 'Easypaisa'),
    Bank('pk_sadapay', 'سادا باي (SadaPay)', 'SadaPay'),
    Bank('pk_nayapay', 'نايا باي (NayaPay)', 'NayaPay'),
  ]),
  Country('IN', 'الهند', 'India', 'INR', [
    Bank('in_sbi', 'بنك الدولة الهندي (SBI)', 'State Bank of India (SBI)'),
    Bank('in_hdfc', 'HDFC Bank', 'HDFC Bank'),
    Bank('in_icici', 'ICICI Bank', 'ICICI Bank'),
    Bank('in_axis', 'Axis Bank', 'Axis Bank'),
    Bank('in_pnb', 'Punjab National Bank', 'Punjab National Bank'),
    Bank('in_kotak', 'Kotak Mahindra Bank', 'Kotak Mahindra Bank'),
    Bank('in_bob', 'Bank of Baroda', 'Bank of Baroda'),
    Bank('in_canara', 'Canara Bank', 'Canara Bank'),
  ], [
    Bank('in_paytm', 'Paytm', 'Paytm'),
    Bank('in_phonepe', 'PhonePe', 'PhonePe'),
    Bank('in_gpay', 'Google Pay', 'Google Pay'),
    Bank('in_amazonpay', 'Amazon Pay', 'Amazon Pay'),
    Bank('in_mobikwik', 'MobiKwik', 'MobiKwik'),
    Bank('in_bhim', 'BHIM UPI', 'BHIM UPI'),
  ]),
  Country('GB', 'المملكة المتحدة', 'United Kingdom', 'GBP', [
    Bank('gb_barclays', 'باركليز', 'Barclays'),
    Bank('gb_hsbc', 'HSBC UK', 'HSBC UK'),
    Bank('gb_lloyds', 'لويدز', 'Lloyds Bank'),
    Bank('gb_natwest', 'ناتويست', 'NatWest'),
    Bank('gb_santander', 'سانتاندر UK', 'Santander UK'),
    Bank('gb_nationwide', 'نيشن وايد', 'Nationwide'),
    Bank('gb_halifax', 'هاليفاكس', 'Halifax'),
    Bank('gb_monzo', 'مونزو', 'Monzo'),
    Bank('gb_starling', 'ستارلينغ', 'Starling Bank'),
  ], [
    Bank('gb_paypal', 'باي بال (PayPal)', 'PayPal'),
    Bank('gb_applepay', 'آبل باي (Apple Pay)', 'Apple Pay'),
    Bank('gb_gpay', 'Google Pay', 'Google Pay'),
    Bank('gb_revolut', 'ريفولوت (Revolut)', 'Revolut'),
    Bank('gb_wise', 'وايز (Wise)', 'Wise'),
  ]),
  Country('US', 'الولايات المتحدة', 'United States', 'USD', [
    Bank('us_chase', 'تشيز (Chase)', 'Chase'),
    Bank('us_bofa', 'بنك أوف أمريكا', 'Bank of America'),
    Bank('us_wells', 'ويلز فارغو', 'Wells Fargo'),
    Bank('us_citi', 'سيتي بنك', 'Citibank'),
    Bank('us_capone', 'كابيتال ون', 'Capital One'),
    Bank('us_usbank', 'يو إس بنك', 'U.S. Bank'),
    Bank('us_pnc', 'PNC Bank', 'PNC Bank'),
    Bank('us_td', 'TD Bank', 'TD Bank'),
  ], [
    Bank('us_paypal', 'باي بال (PayPal)', 'PayPal'),
    Bank('us_venmo', 'فينمو (Venmo)', 'Venmo'),
    Bank('us_cashapp', 'كاش آب (Cash App)', 'Cash App'),
    Bank('us_zelle', 'زيل (Zelle)', 'Zelle'),
    Bank('us_applepay', 'آبل باي (Apple Pay)', 'Apple Pay'),
    Bank('us_gpay', 'Google Pay', 'Google Pay'),
  ]),
  Country('EU', 'منطقة اليورو', 'Eurozone', 'EUR', [
    Bank('eu_db', 'دويتشه بنك', 'Deutsche Bank'),
    Bank('eu_bnp', 'BNP Paribas', 'BNP Paribas'),
    Bank('eu_santander', 'بنك سانتاندر', 'Santander'),
    Bank('eu_ing', 'ING', 'ING'),
    Bank('eu_sg', 'سوسيتيه جنرال', 'Société Générale'),
    Bank('eu_unicredit', 'يونيكريديت', 'UniCredit'),
    Bank('eu_intesa', 'إنتيزا سانباولو', 'Intesa Sanpaolo'),
    Bank('eu_bbva', 'BBVA', 'BBVA'),
    Bank('eu_commerz', 'كومرتس بنك', 'Commerzbank'),
    Bank('eu_n26', 'N26', 'N26'),
  ], [
    Bank('eu_paypal', 'باي بال (PayPal)', 'PayPal'),
    Bank('eu_revolut', 'ريفولوت (Revolut)', 'Revolut'),
    Bank('eu_wise', 'وايز (Wise)', 'Wise'),
    Bank('eu_applepay', 'آبل باي (Apple Pay)', 'Apple Pay'),
    Bank('eu_gpay', 'Google Pay', 'Google Pay'),
  ]),
  Country('XX', 'دولة أخرى', 'Other country', 'USD', [], []),
];

Bank? findBank(String key) {
  for (final b in kGenericBanks) {
    if (b.key == key) return b;
  }
  for (final c in kCountries) {
    for (final b in c.banks) {
      if (b.key == key) return b;
    }
    for (final b in c.wallets) {
      if (b.key == key) return b;
    }
  }
  return null;
}

Country countryByCode(String code) {
  for (final c in kCountries) {
    if (c.code == code) return c;
  }
  return kCountries.first;
}
