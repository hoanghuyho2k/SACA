// FILE: lib/l10n/translations_kriol.dart

/// All Kriol (Australian Indigenous Creole) UI strings keyed by identifier.
const Map<String, String> translationsKriol = {
  // ── Splash ───────────────────────────────────────────────────
  'app_name': 'SACA',
  'app_tagline': 'Smart Adaptive Clinical Assistant',

  // ── Language Selection ───────────────────────────────────────
  'choose_language': 'Pikmad yu lingo',
  'choose_language_alt': 'Choose your language',
  'lang_english': 'English',
  'lang_kriol': 'Kriol',

  // ── Home ─────────────────────────────────────────────────────
  'community_name': 'Jilkminggan Community',
  'home_heading': 'Hau yu go tudei?',
  'home_heading_alt': 'How are you feeling today?',
  'input_voice': 'Tok',
  'input_voice_alt': 'Voice Input',
  'input_text': 'Rait',
  'input_text_alt': 'Text Input',
  'input_picture': 'Pikcha',
  'input_picture_alt': 'Picture Input',

  // ── Q1 ───────────────────────────────────────────────────────
  'q1_heading': 'Wad mekin yu sik?',
  'q1_heading_alt': 'What is the problem?',
  'q1_hint': 'Rait wad yu bin filim...',
  'q1_voice_prompt': 'Pres da maikrofon en tok',

  // ── Q2 ───────────────────────────────────────────────────────
  'q2_heading': 'Hau long yu bin sik?',
  'q2_heading_alt': 'How long has this been going on?',
  'q2_today': 'Tudei',
  'q2_today_alt': 'Today',
  'q2_2_3_days': '2-3 Dei',
  'q2_2_3_days_alt': '2–3 Days',
  'q2_1_week': '1 Wik',
  'q2_1_week_alt': '1 Week',
  'q2_more_week': 'Mor den wan wik',
  'q2_more_week_alt': 'More than a week',

  // ── Q3 ───────────────────────────────────────────────────────
  'q3_heading': 'Hau bad da pen?',
  'q3_heading_alt': 'How bad is the pain?',
  'q3_mild': 'Litlbit pen',
  'q3_mild_alt': 'Mild',
  'q3_moderate': 'Mijimap pen',
  'q3_moderate_alt': 'Moderate',
  'q3_severe': 'Rili bad pen',
  'q3_severe_alt': 'Severe',

  // ── Q4 ───────────────────────────────────────────────────────
  'q4_heading': 'Yu bin teik enimitsin?',
  'q4_heading_alt': 'Have you taken any medicine?',
  'q4_yes': 'Yes',
  'q4_no': 'No',
  'q4_which': 'Wad wan?',
  'q4_which_alt': 'Which medicine?',
  'q4_hint': 'Rait da neim blanga mitsin...',

  // ── Q5 ───────────────────────────────────────────────────────
  'q5_heading': 'Yu gad pen eniwea els?',
  'q5_heading_alt': 'Do you have pain anywhere else?',
  'q5_yes': 'Yes',
  'q5_no': 'No',

  // ── Body Map ─────────────────────────────────────────────────
  'body_map_heading': 'Wea da pen?',
  'body_map_heading_alt': 'Where does it hurt?',
  'body_front': 'Frant',
  'body_back': 'Bek',
  'body_head': 'Ed',
  'body_neck': 'Nek',
  'body_left_shoulder': 'Lef Sholda',
  'body_right_shoulder': 'Rait Sholda',
  'body_chest': 'Jes',
  'body_abdomen': 'Beli',
  'body_upper_arms': 'Ap Aam',
  'body_forearms': 'For Aam',
  'body_hands': 'Man',
  'body_thighs': 'Toupi',
  'body_knees': 'Nis',
  'body_feet': 'Pé',
  'body_left_arm': 'Lef Aam',
  'body_right_arm': 'Rait Aam',
  'body_stomach': 'Beli',
  'body_left_hip': 'Lef Hip',
  'body_right_hip': 'Rait Hip',
  'body_left_leg': 'Lef Leg',
  'body_right_leg': 'Rait Leg',
  'body_left_foot': 'Lef Fut',
  'body_right_foot': 'Rait Fut',
  'body_upper_back': 'Ap Bek',
  'body_lower_back': 'Daun Bek',

  // ── Q6 ───────────────────────────────────────────────────────
  'q6_heading': 'Eniting els yu wanna sei?',
  'q6_heading_alt': 'Anything else you want to tell us?',
  'q6_hint': 'Opshinul — rait yea...',

  // ── Shared ───────────────────────────────────────────────────
  'btn_next': 'Nekst',
  'btn_submit': 'Sendim',
  'btn_back': 'Bek',
  'step_of': 'Step {current} blanga {total}',

  // ── Results ──────────────────────────────────────────────────
  'result_mild_title': 'LITLBIT SIK',
  'result_mild_subtitle': 'Yu ken lukapta yuself la houm',
  'result_moderate_title': 'MIJIMAP SIK',
  'result_moderate_subtitle': 'Go langa klinik sun',
  'result_severe_title': 'RILI BAD SIK',
  'result_severe_subtitle': 'Gedim help stret awei',
  'result_unknown_title': 'UNABLE TO ESTIMATE',
  'result_unknown_subtitle': 'Please speak with a qualified health professional.',
  'advice_unknown': 'This tool could not estimate a result. If you need urgent help, contact local emergency services.',
  'result_what_heard': 'Wad wi bin hirim',
  'result_what_do': 'Wad yu garra du',
  'result_start_again': 'Stat Agen',
  'result_call_help': 'Ringap Blanga Help',
  'result_emergency': 'Imerjinsi',
  'result_clinic': 'Jilkminggan Klinik',

  // ── Advice per severity ──────────────────────────────────────
  'advice_mild':
      'Res la houm. Dringkap plenti woda. Teik paracetamol blanga pen. '
      'If im gitim wers, go langa klinik.',
  'advice_moderate':
      'Yu garra go langa Jilkminggan klinik tudei o tumora. '
      'Kip dringkin woda en res. Teik paracetamol blanga pen.',
  'advice_severe':
      'Dis wan niidim help stret awei. Go langa klinik nau o ringap blanga help. '
      'No weitim — gedim sambadi blanga teikyu.',

  // ── Results fields ───────────────────────────────────────────
  'field_problem': 'Problem',
  'field_duration': 'Hau long',
  'field_pain': 'Pen lebul',
  'field_medicine': 'Mitsin',
  'field_other_pain': 'Nara pen eria',
  'field_notes': 'Mor nots',
  'field_none': 'Nating',
  'field_yes': 'Yes',
  'field_no': 'No',
  'field_input_mode': 'Input',
  'field_voice': 'Tok',
  'field_text': 'Rait',
  'field_picture': 'Pikcha',
};
