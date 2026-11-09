// FILE: lib/l10n/translations_english.dart

/// All English UI strings keyed by identifier.
const Map<String, String> translationsEnglish = {
  // ── Splash ───────────────────────────────────────────────────
  'app_name': 'SACA',
  'app_tagline': 'Smart Adaptive Clinical Assistant',

  // ── Language Selection ───────────────────────────────────────
  'choose_language': 'Choose your language',
  'choose_language_alt': 'Pikmad yu lingo',
  'lang_english': 'English',
  'lang_kriol': 'Kriol',

  // ── Home ─────────────────────────────────────────────────────
  'community_name': 'Jilkminggan Community',
  'home_heading': 'How are you feeling today?',
  'home_heading_alt': 'Hau yu go tudei?',
  'input_voice': 'Voice Input',
  'input_voice_alt': 'Tok',
  'input_text': 'Text Input',
  'input_text_alt': 'Rait',
  'input_picture': 'Picture Input',
  'input_picture_alt': 'Pikcha',

  // ── Q1 ───────────────────────────────────────────────────────
  'q1_heading': 'What is the problem?',
  'q1_heading_alt': 'Wad mekin yu sik?',
  'q1_hint': 'Describe what you are feeling...',
  'q1_voice_prompt': 'Tap the microphone and speak',

  // ── Q2 ───────────────────────────────────────────────────────
  'q2_heading': 'How long has this been going on?',
  'q2_heading_alt': 'Hau long yu bin sik?',
  'q2_today': 'Today',
  'q2_today_alt': 'Tudei',
  'q2_2_3_days': '2–3 Days',
  'q2_2_3_days_alt': '2-3 Dei',
  'q2_1_week': '1 Week',
  'q2_1_week_alt': '1 Wik',
  'q2_more_week': 'More than a week',
  'q2_more_week_alt': 'Mor den wan wik',

  // ── Q3 ───────────────────────────────────────────────────────
  'q3_heading': 'How bad is the pain?',
  'q3_heading_alt': 'Hau bad da pen?',
  'q3_mild': 'Mild',
  'q3_mild_alt': 'Litlbit pen',
  'q3_moderate': 'Moderate',
  'q3_moderate_alt': 'Mijimap pen',
  'q3_severe': 'Severe',
  'q3_severe_alt': 'Rili bad pen',

  // ── Q4 ───────────────────────────────────────────────────────
  'q4_heading': 'Have you taken any medicine?',
  'q4_heading_alt': 'Yu bin teik enimitsin?',
  'q4_yes': 'Yes',
  'q4_no': 'No',
  'q4_which': 'Which medicine?',
  'q4_which_alt': 'Wad wan?',
  'q4_hint': 'Enter the medicine name...',

  // ── Q5 ───────────────────────────────────────────────────────
  'q5_heading': 'Do you have pain anywhere else?',
  'q5_heading_alt': 'Yu gad pen eniwea els?',
  'q5_yes': 'Yes',
  'q5_no': 'No',

  // ── Body Map ─────────────────────────────────────────────────
  'body_map_heading': 'Where does it hurt?',
  'body_map_heading_alt': 'Wea da pen?',
  'body_front': 'Front',
  'body_back': 'Back',
  'body_head': 'Head',
  'body_neck': 'Neck',
  'body_left_shoulder': 'Left Shoulder',
  'body_right_shoulder': 'Right Shoulder',
  'body_chest': 'Chest',
  'body_abdomen': 'Abdomen',
  'body_upper_arms': 'Upper Arms',
  'body_forearms': 'Forearms',
  'body_hands': 'Hands',
  'body_thighs': 'Thighs',
  'body_knees': 'Knees',
  'body_feet': 'Feet',
  'body_left_arm': 'Left Arm',
  'body_right_arm': 'Right Arm',
  'body_stomach': 'Stomach',
  'body_left_hip': 'Left Hip',
  'body_right_hip': 'Right Hip',
  'body_left_leg': 'Left Leg',
  'body_right_leg': 'Right Leg',
  'body_left_foot': 'Left Foot',
  'body_right_foot': 'Right Foot',
  'body_upper_back': 'Upper Back',
  'body_lower_back': 'Lower Back',

  // ── Q6 ───────────────────────────────────────────────────────
  'q6_heading': 'Anything else you want to tell us?',
  'q6_heading_alt': 'Eniting els yu wanna sei?',
  'q6_hint': 'Optional — type here...',

  // ── Shared ───────────────────────────────────────────────────
  'btn_next': 'Next',
  'btn_submit': 'Submit',
  'btn_back': 'Back',
  'step_of': 'Step {current} of {total}',

  // ── Results ──────────────────────────────────────────────────
  'result_mild_title': 'MILD',
  'result_mild_subtitle': 'You can treat this at home',
  'result_moderate_title': 'MODERATE',
  'result_moderate_subtitle': 'Visit the clinic soon',
  'result_severe_title': 'SEVERE',
  'result_severe_subtitle': 'Get help right away',
  'result_unknown_title': 'UNABLE TO ESTIMATE',
  'result_unknown_subtitle': 'Please speak with a qualified health professional.',
  'advice_unknown': 'This tool could not estimate a result. If you need urgent help, contact local emergency services.',
  'result_what_heard': 'What we heard',
  'result_what_do': 'What to do',
  'result_start_again': 'Start Again',
  'result_call_help': 'Call for Help',
  'result_emergency': 'Emergency',
  'result_clinic': 'Jilkminggan Clinic',

  // ── Advice per severity ──────────────────────────────────────
  'advice_mild':
      'Rest at home. Drink plenty of water. Use paracetamol for pain if needed. '
      'If it gets worse, visit the clinic.',
  'advice_moderate':
      'You should visit the Jilkminggan clinic today or tomorrow. '
      'Keep drinking water and resting. Take paracetamol for pain.',
  'advice_severe':
      'This needs urgent attention. Go to the clinic now or call for help. '
      'Do not wait — get someone to take you right away.',

  // ── Results fields ───────────────────────────────────────────
  'field_problem': 'Problem',
  'field_duration': 'Duration',
  'field_pain': 'Pain Level',
  'field_medicine': 'Medicine',
  'field_other_pain': 'Other Pain Areas',
  'field_notes': 'Additional Notes',
  'field_none': 'None',
  'field_yes': 'Yes',
  'field_no': 'No',
  'field_input_mode': 'Input Mode',
  'field_voice': 'Voice',
  'field_text': 'Text',
  'field_picture': 'Picture',
};
