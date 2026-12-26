import 'dart:convert';
import 'package:bloomi/core/localization/app_languages.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' hide TextDirection;

/// Top-level parser for off-UI-thread JSON parsing via compute()
Map<String, String> _parseJsonString(String jsonStr) {
  final Map<String, dynamic> raw = json.decode(jsonStr) as Map<String, dynamic>;
  final map = <String, String>{};
  raw.forEach((k, v) {
    if (v is String) {
      map[k] = v;
    }
  });
  return map;
}

/// Localized strings resource manager for Bloomi supporting 197+ languages.
/// Employs lazy on-demand asset loading, off-UI-thread parsing, and fallback to English.
class BloomiLocalizations {
  final Locale locale;
  final String languageCode;
  final Map<String, String> _translations;

  static final Map<String, String> _fallbackEnglish = {
    'app_name': 'Bloomi',
    'nav_home': 'Home',
    'nav_today': 'Today',
    'nav_plan': 'Plan',
    'nav_food': 'Food',
    'nav_food_diary': 'Food Diary',
    'nav_workout': 'Workout Log',
    'nav_health': 'Health',
    'nav_profile': 'Profile',
    'save': 'Save',
    'cancel': 'Cancel',
    'delete': 'Delete',
    'edit': 'Edit',
    'done': 'Done',
    'close': 'Close',
    'back': 'Back',
    'next': 'Next',
    'continue_btn': 'Continue',
    'confirm': 'Confirm',
    'search': 'Search',
    'filter': 'Filter',
    'all': 'All',
    'active': 'Active',
    'today': 'Today',
    'yesterday': 'Yesterday',
    'tomorrow': 'Tomorrow',
    'add': 'Add',
    'remove': 'Remove',
    'refresh': 'Refresh',
    'retry': 'Retry',
    'error': 'Error',
    'success': 'Success',
    'loading': 'Loading...',
    'no_data': 'No data available',
    'offline': 'Offline Mode',
    'offline_sub': 'Changes will sync once reconnected',
    'undo': 'Undo',
    'portion': 'Portion',
    'quantity': 'Quantity',
    'unit': 'Unit',
    'clear': 'Clear',
    'select': 'Select',
    'apply': 'Apply',
    'reset': 'Reset',
    'ok': 'OK',
    'yes': 'Yes',
    'no': 'No',
    'optional': 'Optional',
    'calories': 'Calories',
    'protein': 'Protein',
    'carbs': 'Carbs',
    'fat': 'Fat',
    'fiber': 'Fiber',
    'water': 'Water',
    'steps': 'Steps',
    'kcal': 'kcal',
    'grams': 'g',
    'milliliters': 'ml',
    'kilograms': 'kg',
    'pounds': 'lbs',
    'centimeters': 'cm',
    'inches': 'in',
    'bpm': 'bpm',
    'hours': 'hrs',
    'minutes': 'mins',
    'serving': 'Serving',
    'servings': 'Servings',
    'serving_size': 'Serving Size',
    'per_100g': 'per 100g',
    'india': 'India',
    'asia': 'Asia',
    'europe': 'Europe',
    'middle_east': 'Middle East',
    'africa': 'Africa',
    'americas': 'Americas',
    'home_title': 'Home',
    'home_greeting_morning': 'Good Morning',
    'home_greeting_afternoon': 'Good Afternoon',
    'home_greeting_evening': 'Good Evening',
    'home_streak_title': 'Blossom Streak',
    'home_streak_days': '{count, plural, =0{0 days streak} =1{1 day streak} other{{count} days streak}}',
    'home_calories_burned': 'Burned',
    'home_calories_budget': 'Calorie Budget',
    'home_calories_remaining': '{kcal} kcal remaining',
    'home_water_title': 'Daily Hydration',
    'home_water_goal': '{current} / {target} ml',
    'home_steps_title': 'Steps Walked',
    'home_quick_actions': 'Quick Actions',
    'home_log_meal': 'Log Meal',
    'home_log_water': 'Log Water',
    'home_log_workout': 'Log Workout',
    'home_log_weight': 'Log Weight',
    'home_insights_title': 'Today\'s Insights',
    'home_quote': 'Small healthy choices create blooming transformations.',
    'home_ai_coach_tip': 'Bloomi AI Coach',
    'home_surroundings': 'Surroundings & Air',
    'home_notifications': 'Notifications',
    'home_daily_score': 'Daily Wellness Score',
    'home_view_all': 'View All',
    'food_diary_title': 'Food Diary',
    'food_breakfast': 'Breakfast',
    'food_lunch': 'Lunch',
    'food_dinner': 'Dinner',
    'food_snacks': 'Snacks',
    'food_add_food': 'Add Food',
    'food_edit_food': 'Edit Food',
    'food_add_breakfast': 'Add Breakfast',
    'food_add_lunch': 'Add Lunch',
    'food_add_dinner': 'Add Dinner',
    'food_add_snack': 'Add Snack',
    'food_total_calories': 'Total Calories',
    'food_empty_meal': 'No foods logged for this meal yet',
    'food_empty_diary': 'No meals logged for this day',
    'food_log_first_meal': 'Tap + to log your first delicious meal',
    'food_quick_add': 'Quick Add',
    'food_search_hint': 'Search dishes, fruits, dal, roti...',
    'food_custom_recipe': 'Custom Food & Recipe',
    'food_scan_barcode': 'Scan Barcode',
    'food_camera_scan': 'AI Food Scanner',
    'food_recent': 'Recent Foods',
    'food_favourites': 'Favourites',
    'food_macro_summary': 'Macronutrient Breakdown',
    'food_delete_meal_confirm': 'Are you sure you want to remove this item?',
    'food_item_deleted': 'Food item removed',
    'food_remaining': 'remaining',
    'food_consumed': 'consumed',
    'food_of_target': 'of {target} kcal',
    'foodSearch_title': 'Search Foods',
    'foodSearch_scan_barcode': 'Scan Barcode',
    'foodSearch_take_photo': 'Snap Food Photo',
    'foodSearch_custom_food': 'Create Custom Food',
    'foodSearch_recent_searches': 'Recent Searches',
    'foodSearch_popular': 'Popular Dishes',
    'foodSearch_no_results': 'No foods matching your search',
    'barcode_title': 'Barcode Scanner',
    'barcode_align': 'Align barcode inside the camera frame',
    'barcode_not_found': 'Product not found in database',
    'barcode_premium_feature': 'Barcode scanning is available with Bloomi Pro',
    'camera_title': 'AI Food Scanner',
    'camera_tap_hint': 'Take a clear photo of your dish',
    'camera_analysing': 'Analysing food plate...',
    'camera_detected': 'Detected items',
    'camera_flash': 'Toggle Flash',
    'camera_retake': 'Retake Photo',
    'camera_confirm_food': 'Confirm Items',
    'customFood_title': 'Custom Food & Recipe',
    'customFood_name_hint': 'Dish or ingredient name',
    'customFood_calories_hint': 'Calories (kcal)',
    'customFood_protein_hint': 'Protein (g)',
    'customFood_carbs_hint': 'Carbs (g)',
    'customFood_fat_hint': 'Fat (g)',
    'customFood_save': 'Save Recipe',
    'water_tracker_title': 'Water Tracker',
    'water_daily_target': 'Daily Hydration Goal',
    'water_logged_today': 'Logged Today',
    'water_add_glass': '+250 ml Glass',
    'water_add_bottle': '+500 ml Bottle',
    'water_custom_amount': 'Custom Amount',
    'water_reminder_tip': 'Drink water regularly throughout the day for steady energy.',
    'water_logged_toast': 'Logged {amount} ml of water 💧',
    'workout_title': 'Workout Log',
    'workout_add_exercise': 'Add Workout',
    'workout_cardio': 'Cardio',
    'workout_strength': 'Strength',
    'workout_yoga': 'Yoga & Flexibility',
    'workout_duration': 'Duration',
    'workout_intensity': 'Intensity',
    'workout_calories_burned': 'Calories Burned',
    'workout_empty': 'No workouts logged today',
    'workout_save_success': 'Workout saved successfully!',
    'workout_type': 'Workout Type',
    'workout_notes': 'Notes & Reflections',
    'health_overview_title': 'Health & Vitals',
    'health_heart_rate': 'Heart Rate',
    'health_blood_oxygen': 'Blood Oxygen (SpO2)',
    'health_blood_pressure': 'Blood Pressure',
    'health_blood_glucose': 'Blood Glucose',
    'health_body_temperature': 'Body Temperature',
    'health_sleep_tracking': 'Sleep Tracking',
    'health_weight_tracking': 'Weight & Body Composition',
    'health_waist_hip': 'Waist-to-Hip Ratio',
    'health_devices_hub': 'Devices & Smartwatch Hub',
    'health_sync_now': 'Sync Health Data',
    'health_last_synced': 'Last synced: {time}',
    'health_manual_entry': 'Manual Health Entry',
    'health_metric_detail': 'Metric Details',
    'health_connected_sensors': 'Connected Health Sensors',
    'plan_title': 'Daily Plan',
    'plan_weekly_title': 'Weekly Wellness Plan',
    'plan_calorie_target': 'Calorie Target',
    'plan_water_target': 'Hydration Target',
    'plan_step_target': 'Step Target',
    'plan_sleep_target': 'Sleep Target',
    'plan_meal_suggestions': 'Meal Suggestions',
    'plan_healthy_habits': 'Healthy Habits & Tips',
    'plan_coach_advice': 'Bloomi AI Coach Recommendations',
    'plan_generated_title': 'Personalized Daily Schedule',
    'profile_title': 'Profile',
    'profile_edit': 'Edit Profile',
    'profile_name': 'Name',
    'profile_age': 'Age',
    'profile_gender': 'Gender',
    'profile_height': 'Height',
    'profile_weight': 'Weight',
    'profile_goal': 'Primary Goal',
    'profile_activity_level': 'Activity Level',
    'profile_stats': 'My Wellness Stats',
    'profile_saved': 'Profile updated successfully',
    'profile_bmi': 'Body Mass Index (BMI)',
    'profile_membership': 'Membership',
    'settings': 'Settings',
    'preferences_habits': 'PREFERENCES & HABITS',
    'appearance_theme': 'Appearance & Theme',
    'appearance_theme_sub': 'Dark, Light, System Mode & App Background Options',
    'permissions': 'Permissions & System Access',
    'permissions_sub': 'Health Connect, Step Sensors, GPS, Notifications & Camera',
    'reminders_notifications': 'Reminders & Notifications',
    'reminders_sub': 'Meal times, water, weight check-in & bedtime reminders',
    'units_of_measurement': 'Units of Measurement',
    'units_sub': 'Metric (kg, cm, ml, km) or Imperial (lbs, ft/in, fl oz)',
    'app_language': 'App Language',
    'language_sub': 'English, हिन्दी (Hindi), Hinglish & 195+ global languages',
    'home_screen_widgets': 'Home Screen Widgets',
    'widgets_sub': 'Live Android widgets: Hub, Steps, Water, Nutrition & Mascot',
    'wear_os_watch_app': 'Wear OS Watch App',
    'wear_os_sub': 'Smartwatch companion, tiles, complications & live vitals',
    'goals_wellness': 'GOALS & WELLNESS INSIGHTS',
    'nutrition_targets': 'Nutrition Targets & Macro Split',
    'nutrition_targets_sub': 'Calorie target, protein, carbs, fat & water goal',
    'weekly_recap': 'Weekly Wellness Recap',
    'weekly_recap_sub': '7-day calorie average, macro ratio & best day',
    'streaks_milestones': 'Streaks & Milestones',
    'streaks_sub': 'Active blossom streaks, badges & achievements',
    'connected_devices': 'CONNECTED DEVICES & ECOSYSTEM',
    'devices_hub': 'Devices & Smartwatch Hub',
    'devices_hub_sub': 'Health Connect, Galaxy Watch, Pixel Watch, Garmin',
    'surroundings_weather': 'Surroundings & Weather',
    'surroundings_sub': 'Air quality (AQI), UV index & weather hydration tips',
    'bloomi_pro': 'Bloomi Pro Subscription',
    'bloomi_pro_sub': 'AI Plan Coach, 5 home screen widgets & vitals tracking',
    'about_security': 'ABOUT & SECURITY',
    'about_bloomi': 'About Bloomi',
    'about_bloomi_sub': 'Build specifications, version, attributions',
    'privacy_policy': 'Privacy Policy',
    'privacy_policy_sub': 'Offline-first, on-device data architecture',
    'terms_conditions': 'Terms & Conditions',
    'terms_conditions_sub': 'Terms of service and wellness guidelines',
    'delete_account': 'Delete Account & Data',
    'delete_account_sub': 'Irreversibly erase local SQLite data and cloud backups',
    'healthy_habits': 'Build gentle, lasting wellness habits',
    'all_logs': 'My Tracked Data & Logs',
    'search_language': 'Search by language or native script...',
    'languages_available': 'Languages Available',
    'no_matching_languages': 'No matching languages found',
    'try_searching': 'Try searching by native script or English spelling',
    'partially_translated': 'Partially translated',
    'complete_translation': 'Complete',
    'language_changed_toast': 'Language set to {name} ({nativeName})',
    'detected_country': 'Detected Country',
    'suggested_for_country': 'Suggested for {country}',
    'all_languages': 'All Languages',
    'choose_language': 'Choose App Language',
    'choose_language_desc': 'Select your preferred language. Bloomi supports 150+ languages with country auto-detection.',
    'continue_to_about_you': 'Continue to About You',
    'auto_detected': 'Auto-detected',
    'surroundings_title': 'Surroundings & Environment',
    'surroundings_aqi': 'Air Quality Index',
    'surroundings_uv': 'UV Index',
    'surroundings_temp': 'Temperature',
    'surroundings_humidity': 'Humidity',
    'surroundings_hydration_advice': 'Stay well hydrated in current weather conditions.',
    'surroundings_refresh': 'Refresh Weather',
    'food_quick_search': 'Search Food',
    'food_quick_barcode': 'Scan Barcode 👑',
    'food_quick_water': 'Add Water',
    'food_quick_custom': 'Custom Food',
    'surroundings_good': 'Good',
    'surroundings_moderate': 'Moderate',
    'surroundings_unhealthy': 'Unhealthy',
    'notifications_title': 'Notifications & Alerts',
    'notifications_empty': 'No new notifications',
    'notifications_mark_read': 'Mark All as Read',
    'notifications_clear': 'Clear All',
    'reminders': 'Reminder Settings',
    'notifications': 'Notifications',
    'reminders_breakfast_title': 'Breakfast Reminder 🍳',
    'reminders_breakfast_body': 'Good morning! Time for a nourishing breakfast at {time}.',
    'reminders_lunch_title': 'Lunch Reminder 🥗',
    'reminders_lunch_body': 'Pause and enjoy a balanced, mindful lunch at {time}.',
    'reminders_dinner_title': 'Dinner Reminder 🍲',
    'reminders_dinner_body': 'Time for a light, satisfying dinner at {time}.',
    'reminders_water_title': 'Hydration Nudge 💧',
    'reminders_water_body': 'Time to drink a fresh glass of water! ({time})',
    'reminders_weight_title': 'Weekly Weigh-in ⚖️',
    'reminders_weight_body': 'Track your weekly body metrics on Bloomi ({time}).',
    'reminders_sleep_title': 'Bedtime Wind-down 🌙',
    'reminders_sleep_body': 'Unwind and prepare for a restful sleep ({time}).',
    'onboard_welcome': 'Welcome to Bloomi',
    'onboard_sub': 'Your friendly, offline-first health and nutrition companion.',
    'onboard_get_started': 'Get Started',
    'onboard_sign_in': 'Sign In',
    'onboard_skip': 'Skip',
    'onboard_choose_goal': 'What is your primary wellness goal?',
    'onboard_goal_weight_loss': 'Gentle Weight Loss',
    'onboard_goal_muscle': 'Muscle Gain & Strength',
    'onboard_goal_energy': 'Daily Energy & Vitality',
    'onboard_goal_habits': 'Healthy Mindful Eating',
    'onboard_about_you': 'Tell Us About Yourself',
    'onboard_lifestyle': 'Your Daily Routine',
    'onboard_permissions_title': 'Permissions & System Access',
    'onboard_permissions_sub': 'Grant access to sync steps, workouts, and reminders.',
    'onboard_plan_ready_title': 'Your Custom Plan is Ready!',
    'onboard_plan_ready_sub': 'We crafted a gentle, personalized nutrition and wellness roadmap just for you.',
    'onboard_enter_bloomi': 'Enter Bloomi',
    'insights_weekly_report': 'Weekly Wellness Recap',
    'insights_best_day': 'Best Consistency Day: {day}',
    'insights_streaks_badges': 'Streaks & Milestones',
    'insights_unlocked_on': 'Unlocked on {date}',
    'insights_keep_going': 'Keep up the fantastic progress!',
    'widgets_title': 'Home Screen Widgets',
    'widgets_active_count': 'Active Widgets: {count}',
    'widgets_hub_title': 'Bloomi Wellness Hub',
    'widgets_steps_title': 'Steps & Active Ring',
    'widgets_water_title': 'Hydration Quick Log',
    'widgets_mascot_title': 'Bloomi Mascot Companion',
    'wear_os_title': 'Wear OS Smartwatch',
    'wear_os_connected': 'Connected to Watch',
    'wear_os_sync': 'Sync Watch Data',
    'theme_title': 'Appearance & Theme',
    'theme_mode': 'Theme Mode',
    'theme_light': 'Light',
    'theme_dark': 'Dark',
    'theme_system': 'System Default',
    'theme_background_palette': 'Background Palette',
    'units_title': 'Units of Measurement',
    'units_metric': 'Metric (kg, cm, ml)',
    'units_imperial': 'Imperial (lbs, in, fl oz)',
    'home_unable_load': 'Unable to load dashboard',
    'home_health_permission_req': 'Health Connect Permission Required',
    'home_health_permission_desc': 'Bloomi requires Health Connect permission to pull real steps, heart rate, and sync mobile home widgets in real time.',
    'home_allow_health': 'Allow Health Connect',
    'home_ready_mindful_day': 'Ready for a mindful day? ✨',
    'home_quick_add': 'Quick Add',
    'home_live_gps': 'Live GPS',
    'home_calories_remaining_label': 'CALORIES REMAINING',
    'home_eaten_target': 'Eaten: {consumed} / {target} kcal',
    'home_tap_water_tracker': 'Tap for Water Tracker 💧',
    'home_water_goal_reached': 'Daily goal reached 🎉',
    'home_water_to_daily_goal': '{remaining} ml to daily goal',
    'home_details': 'Details',
    'home_upgrade_plan_desc': 'Upgrade to unlock personalized daily targets & AI plan',
    'home_unlock': 'Unlock 👑',
    'home_quick_log_hint': 'Quickly record a wellness entry',
    'food_serving_size': 'Serving Size',
    'food_serving_grams': 'Serving (g)',
    'food_number_servings': 'Number of Servings',
    'food_calories_per_serving': 'Calories per serving',
    'food_recipe_ingredients': 'Ingredients',
    'food_recipe_add_ingredient': 'Add Ingredient',
    'food_recipe_directions': 'Instructions & Notes',
    'food_recipe_total': 'Total Recipe Nutrition',
    'food_recipe_per_serving': 'Per Serving Nutrition',
    'food_recipe_saved_toast': 'Custom food saved successfully!',
    'food_barcode_found': 'Product Found!',
    'food_barcode_not_found_desc': 'We could not find this barcode in the open database. You can add it as a custom food.',
    'food_add_custom_btn': 'Add Custom Food',
    'food_scan_again': 'Scan Again',
    'food_review_items': 'Review Detected Foods',
    'food_review_hint': 'Adjust quantities or remove any unrecognized item',
    'food_log_selected': 'Log Selected Foods',
    'food_favourites_title': 'Favourite Foods',
    'food_recent_title': 'Recent Foods',
    'food_no_favourites': 'No favourite foods yet. Tap heart on any food to save here.',
    'food_no_recents': 'No recently logged foods found.',
    'food_nutrition_details_title': 'Daily Nutrition Details',
    'food_macro_protein_label': 'Protein Breakdown',
    'food_macro_carbs_label': 'Carbs Breakdown',
    'food_macro_fat_label': 'Fat Breakdown',
    'food_macro_fiber_label': 'Fiber Breakdown',
    'food_daily_target_comparison': 'Target Comparison',
    'food_target_label': 'Target: {target}',
    'food_edit_entry': 'Edit Diary Entry',
    'food_delete_entry': 'Delete Entry',
    'food_grams_short': '{grams}g',
    'food_kcal_short': '{kcal} kcal',
    'water_progress': '{current} of {target} ml',
    'water_intake_history': 'Today\'s Water Logs',
    'water_no_logs_today': 'No water logged yet today. Hydrate and tap a quick add button!',
    'water_adjust_goal': 'Adjust Daily Goal',
    'health_connect_banner': 'Connected to Health Connect',
    'health_vitals_summary': 'Daily Health Vitals',
    'health_latest_heart_rate': 'Latest Heart Rate',
    'health_latest_bp': 'Blood Pressure',
    'health_latest_spo2': 'Blood Oxygen',
    'health_latest_glucose': 'Blood Glucose',
    'health_latest_weight': 'Weight',
    'health_latest_sleep': 'Sleep Duration',
    'health_add_manual': 'Add Manual Measurement',
    'health_history_trends': 'Historical Trends',
    'health_sync_success': 'Health data synced successfully!',
    'health_metric_sleep_hours': '{hours} hrs {mins} mins',
    'health_metric_weight_val': '{val} kg',
    'health_metric_hr_val': '{bpm} bpm',
    'health_metric_spo2_val': '{pct}%',
    'health_metric_bp_val': '{systolic}/{diastolic} mmHg',
    'health_metric_glucose_val': '{val} mg/dL',
    'health_devices_title': 'Connected Devices & Wearables',
    'health_devices_desc': 'Manage paired smartwatches, fitness trackers, and health sensors.',
    'health_workout_editor_title': 'Edit Workout',
    'health_workout_name_label': 'Workout Name',
    'health_workout_duration_label': 'Duration (minutes)',
    'health_workout_calories_label': 'Estimated Calories (kcal)',
    'health_workout_date_label': 'Date and Time',
    'plan_daily_wellness_roadmap': 'Your Personalized Roadmap',
    'plan_morning_routine': 'Morning Routine',
    'plan_afternoon_routine': 'Midday Wellness',
    'plan_evening_routine': 'Evening Wind-Down',
    'plan_coach_badge': 'Bloomi AI Coach',
    'plan_weekly_overview': '7-Day Wellness Focus',
    'plan_targets_title': 'Wellness Targets & Goals',
    'plan_calorie_budget_label': 'Daily Calorie Budget',
    'plan_water_budget_label': 'Daily Water Target',
    'plan_step_budget_label': 'Daily Step Goal',
    'plan_macro_split_label': 'Macronutrient Ratio',
    'profile_personal_details': 'Personal Details',
    'profile_body_stats': 'Body Measurements',
    'profile_app_preferences': 'Preferences & App Settings',
    'profile_edit_name_hint': 'Your name',
    'profile_edit_height_hint': 'Height ({unit})',
    'profile_edit_weight_hint': 'Weight ({unit})',
    'profile_edit_age_hint': 'Age',
    'profile_gender_male': 'Male',
    'profile_gender_female': 'Female',
    'profile_gender_other': 'Other / Prefer not to say',
    'profile_activity_sedentary': 'Sedentary (Little to no exercise)',
    'profile_activity_light': 'Lightly Active (1-3 days/week)',
    'profile_activity_moderate': 'Moderately Active (3-5 days/week)',
    'profile_activity_very': 'Very Active (6-7 days/week)',
    'settings_wear_os_header': 'Wear OS Companion App',
    'settings_wear_os_desc': 'Install the Bloomi tile and complication on your Wear OS watch to glance at calories, water, and steps.',
    'settings_widgets_header': 'Interactive Android Widgets',
    'settings_widgets_desc': 'Pin real-time widgets on your device home screen for instant updates.',
    'settings_about_header': 'About Bloomi',
    'settings_about_version': 'Version 1.0.0',
    'settings_about_build': 'Build 100',
    'settings_about_credits': 'Crafted with care for mindful, healthy living.',
    'settings_terms_header': 'Terms and Conditions',
    'settings_privacy_header': 'Privacy Policy',
    'settings_delete_header': 'Delete Account & Data',
    'settings_delete_warning': 'This action cannot be undone. All your meals, workouts, vitals, and profile will be permanently deleted.',
    'settings_delete_confirm_btn': 'Permanently Delete',
    'onboard_welcome_headline': 'Welcome to Bloomi ✨',
    'onboard_welcome_tagline': 'Gentle, mindful wellness tracking designed around your life.',
    'onboard_step_about': 'About You',
    'onboard_step_goals': 'Your Goals',
    'onboard_step_lifestyle': 'Daily Habits',
    'onboard_step_permissions': 'Permissions',
    'onboard_step_plan': 'Ready!',
    'onboard_health_connect_perm': 'Health Connect Access',
    'onboard_step_sensors_perm': 'Step Counter Sensor',
    'onboard_notif_perm': 'Mindful Reminders & Notifications',
    'onboard_camera_perm': 'Camera (Barcode & Food Scanner)',
    'onboard_grant_permissions': 'Grant Permissions',
    'onboard_continue_dashboard': 'Open Dashboard',
    'notif_channel_hydration_name': 'Hydration Nudges',
    'notif_channel_hydration_desc': 'Gentle water reminders throughout the day',
    'notif_channel_nutrition_name': 'Meal & Nutrition Reminders',
    'notif_channel_nutrition_desc': 'Breakfast, lunch, and dinner reminder alerts',
    'notif_channel_steps_name': 'Step Milestones',
    'notif_channel_steps_desc': 'Celebrations when reaching daily step targets',
    'notif_channel_vitals_name': 'Health & Vitals Checks',
    'notif_channel_vitals_desc': 'Weight and bedtime wind-down reminders',
    'notif_action_log_water': '💧 Log +250ml',
    'notif_action_snooze': 'Snooze 15m',
    'notif_action_log_meal': '🥗 Log Meal',
  };

  static final Map<String, Map<String, String>> _cache = {
    'en': _fallbackEnglish,
  };

  static Map<String, String> get fallbackEnglish => _fallbackEnglish;

  BloomiLocalizations(
    this.locale,
    this.languageCode, [
    Map<String, String>? translations,
  ]) : _translations = translations ?? {};

  static BloomiLocalizations of(BuildContext context) {
    return Localizations.of<BloomiLocalizations>(context, BloomiLocalizations) ??
        BloomiLocalizations(const Locale('en'), 'en', _fallbackEnglish);
  }

  /// Resolve clean code string for a locale
  static String resolveCleanCode(Locale locale) {
    if (locale.languageCode.toLowerCase() == 'hinglish') return 'hinglish';
    if (locale.countryCode != null && locale.countryCode!.isNotEmpty) {
      return '${locale.languageCode}-${locale.countryCode}'.toLowerCase();
    }
    return locale.languageCode.toLowerCase();
  }

  /// Asynchronously loads strings for the given locale using compute off the UI thread
  static Future<BloomiLocalizations> load(Locale locale) async {
    final cleanCode = resolveCleanCode(locale);
    final baseCode = cleanCode.contains('-') ? cleanCode.split('-').first : cleanCode;

    // 1. Check in-memory cache
    if (_cache.containsKey(cleanCode)) {
      applySafeIntlLocale(cleanCode);
      return SynchronousFuture<BloomiLocalizations>(
        BloomiLocalizations(locale, cleanCode, _cache[cleanCode]!),
      );
    }

    // 2. Lazy load selected language asset
    Map<String, String>? loadedMap;
    try {
      final jsonStr = await rootBundle.loadString('assets/l10n/$cleanCode.json');
      loadedMap = kReleaseMode
          ? await compute(_parseJsonString, jsonStr)
          : _parseJsonString(jsonStr);
    } catch (_) {
      if (baseCode != cleanCode) {
        try {
          final jsonStr = await rootBundle.loadString('assets/l10n/$baseCode.json');
          loadedMap = kReleaseMode
              ? await compute(_parseJsonString, jsonStr)
              : _parseJsonString(jsonStr);
        } catch (_) {}
      }
    }

    loadedMap ??= _fallbackEnglish;
    _cache[cleanCode] = loadedMap;
    applySafeIntlLocale(cleanCode);

    return BloomiLocalizations(locale, cleanCode, loadedMap);
  }

  /// Safely sets Intl.defaultLocale without ever throwing ArgumentError: Invalid argument (locale)
  /// or LocaleDataException. Strictly verifies formatting capability before setting; falls back safely to 'en'.
  static void applySafeIntlLocale(String code) {
    try {
      final clean = code.replaceAll('-', '_');
      try {
        DateFormat.d(clean).format(DateTime.now());
        Intl.defaultLocale = clean;
        return;
      } catch (_) {}

      final base = clean.split('_').first;
      try {
        DateFormat.d(base).format(DateTime.now());
        Intl.defaultLocale = base;
        return;
      } catch (_) {}

      Intl.defaultLocale = 'en';
    } catch (_) {
      Intl.defaultLocale = 'en';
    }
  }

  /// Translates a key, evaluates ICU plurals if present, and interpolates placeholders
  String text(String key, {Map<String, dynamic>? args}) {
    String? raw = _translations[key];
    if (raw == null || raw.isEmpty) {
      raw = _fallbackEnglish[key] ?? key;
    }

    if (raw.contains(', plural,')) {
      raw = _evaluateIcuPlural(raw, args);
    }

    return _interpolate(raw, args);
  }

  /// Alias for text(...)
  String translate(String key, [Map<String, dynamic>? args]) => text(key, args: args);

  /// Shorthand for count-based strings
  String plural(String key, num count, {Map<String, dynamic>? args}) {
    final combined = <String, dynamic>{'count': count, ...?args};
    return text(key, args: combined);
  }

  static String _evaluateIcuPlural(String template, Map<String, dynamic>? args) {
    final pluralIndex = template.indexOf(', plural,');
    if (pluralIndex == -1) return template;

    final int openBrace = template.lastIndexOf('{', pluralIndex);
    if (openBrace == -1) return template;

    final varName = template.substring(openBrace + 1, pluralIndex).trim();

    int depth = 1;
    int i = openBrace + 1;
    while (i < template.length && depth > 0) {
      if (template[i] == '{') {
        depth++;
      } else if (template[i] == '}') {
        depth--;
      }
      i++;
    }

    if (depth != 0) return template;
    final closeBrace = i - 1;

    final branchesStr = template.substring(pluralIndex + ', plural,'.length, closeBrace).trim();
    final branches = _parseBranches(branchesStr);

    final countVal = args?[varName];
    final num count = (countVal is num)
        ? countVal
        : (num.tryParse(countVal?.toString() ?? '0') ?? 0);

    String? selected;
    final exactKey = '=$count';
    if (branches.containsKey(exactKey)) {
      selected = branches[exactKey];
    } else if (count == 0 && branches.containsKey('zero')) {
      selected = branches['zero'];
    } else if (count == 1 && branches.containsKey('one')) {
      selected = branches['one'];
    } else if (count == 2 && branches.containsKey('two')) {
      selected = branches['two'];
    } else if (branches.containsKey('other')) {
      selected = branches['other'];
    } else if (branches.isNotEmpty) {
      selected = branches.values.first;
    }

    selected ??= '';
    final evaluated = template.substring(0, openBrace) + selected + template.substring(closeBrace + 1);
    return evaluated.contains(', plural,') ? _evaluateIcuPlural(evaluated, args) : evaluated;
  }

  static Map<String, String> _parseBranches(String str) {
    final branches = <String, String>{};
    int i = 0;
    while (i < str.length) {
      while (i < str.length && (str[i] == ' ' || str[i] == '\t' || str[i] == '\n' || str[i] == '\r')) {
        i++;
      }
      if (i >= str.length) break;

      final nameStart = i;
      while (i < str.length && str[i] != '{' && str[i] != ' ' && str[i] != '\t') {
        i++;
      }
      final name = str.substring(nameStart, i).trim();

      while (i < str.length && str[i] != '{') {
        i++;
      }
      if (i >= str.length) break;
      i++;

      final contentStart = i;
      int depth = 1;
      while (i < str.length && depth > 0) {
        if (str[i] == '{') {
          depth++;
        } else if (str[i] == '}') {
          depth--;
        }
        i++;
      }
      final content = str.substring(contentStart, depth == 0 ? i - 1 : i);
      if (name.isNotEmpty) {
        branches[name] = content;
      }
    }
    return branches;
  }

  static String _interpolate(String text, Map<String, dynamic>? args) {
    if (args == null || args.isEmpty) return text;
    var result = text;
    args.forEach((k, v) {
      result = result.replaceAll('{$k}', v.toString());
    });
    return result;
  }

  bool get isRTL => AppLanguage.isRtlCode(languageCode);
  TextDirection get textDirection => isRTL ? TextDirection.rtl : TextDirection.ltr;
}

class BloomiLocalizationsDelegate extends LocalizationsDelegate<BloomiLocalizations> {
  const BloomiLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<BloomiLocalizations> load(Locale locale) => BloomiLocalizations.load(locale);

  @override
  bool shouldReload(BloomiLocalizationsDelegate old) => false;
}

/// Fallback Material Localizations Delegate that ensures non-standard language codes
/// (e.g. hinglish, bho, hne, raj) do not crash Flutter's Material widgets.
class FallbackMaterialLocalizationsDelegate extends LocalizationsDelegate<MaterialLocalizations> {
  const FallbackMaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) {
    if (GlobalMaterialLocalizations.delegate.isSupported(locale)) {
      return GlobalMaterialLocalizations.delegate.load(locale);
    }
    final fallback = _resolveFallback(locale);
    return GlobalMaterialLocalizations.delegate.load(fallback);
  }

  static Locale _resolveFallback(Locale locale) {
    final code = locale.languageCode.toLowerCase();
    const indianLangs = {
      'bho', 'raj', 'hne', 'bgc', 'mag', 'mwr', 'awa', 'tcy', 'gbm',
      'kfy', 'kha', 'grt', 'lus', 'trp', 'lbj', 'new', 'mai', 'kok',
      'doi', 'mni', 'brx', 'sat', 'sa', 'hinglish'
    };
    if (indianLangs.contains(code)) {
      return const Locale('hi');
    }
    return const Locale('en');
  }

  @override
  bool shouldReload(FallbackMaterialLocalizationsDelegate old) => false;
}

/// Fallback Cupertino Localizations Delegate that ensures non-standard language codes
/// do not crash Cupertino pickers and date pickers.
class FallbackCupertinoLocalizationsDelegate extends LocalizationsDelegate<CupertinoLocalizations> {
  const FallbackCupertinoLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<CupertinoLocalizations> load(Locale locale) {
    if (GlobalCupertinoLocalizations.delegate.isSupported(locale)) {
      return GlobalCupertinoLocalizations.delegate.load(locale);
    }
    final fallback = FallbackMaterialLocalizationsDelegate._resolveFallback(locale);
    return GlobalCupertinoLocalizations.delegate.load(fallback);
  }

  @override
  bool shouldReload(FallbackCupertinoLocalizationsDelegate old) => false;
}

/// Extension on BuildContext for clean localization shorthand: context.tr('key')
extension LocalizationExtension on BuildContext {
  String tr(String key, [Map<String, dynamic>? args]) =>
      BloomiLocalizations.of(this).text(key, args: args);

  String trPlural(String key, num count, [Map<String, dynamic>? args]) =>
      BloomiLocalizations.of(this).plural(key, count, args: args);

  bool get isRtl => BloomiLocalizations.of(this).isRTL;

  Locale get currentLocale => BloomiLocalizations.of(this).locale;

  String formatDate(DateTime date, [String pattern = 'd MMM']) {
    try {
      final loc = BloomiLocalizations.of(this).languageCode.replaceAll('-', '_');
      final safeLoc = dateTimeSymbolMap().containsKey(loc)
          ? loc
          : (dateTimeSymbolMap().containsKey(loc.split('_').first) ? loc.split('_').first : 'en');
      return DateFormat(pattern, safeLoc).format(date);
    } catch (_) {
      try {
        return DateFormat(pattern, 'en').format(date);
      } catch (_) {
        return '${date.day}/${date.month}/${date.year}';
      }
    }
  }

  String formatTime(DateTime time, [String pattern = 'h:mm a']) {
    try {
      final loc = BloomiLocalizations.of(this).languageCode.replaceAll('-', '_');
      final safeLoc = dateTimeSymbolMap().containsKey(loc)
          ? loc
          : (dateTimeSymbolMap().containsKey(loc.split('_').first) ? loc.split('_').first : 'en');
      return DateFormat(pattern, safeLoc).format(time);
    } catch (_) {
      try {
        return DateFormat(pattern, 'en').format(time);
      } catch (_) {
        return '${time.hour}:${time.minute.toString().padLeft(2, '0')}';
      }
    }
  }
}
