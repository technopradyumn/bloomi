import 'dart:convert';
import 'dart:io';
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
    'nav_exercise': 'Exercise',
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
    // Guided Exercise Module
    'ex_guided_title': 'Guided Workouts',
    'ex_guided_badge': 'GUIDED · FREE',
    'ex_guided_subtitle': 'Follow step-by-step timed routines with voice cues',
    'ex_workout_log_card_title': 'Workout Log & History',
    'ex_workout_log_card_sub': 'View logged workouts, calories & add sessions',
    'ex_start_all': 'Start all',
    'ex_start_exercise': 'Start',
    'ex_resume_banner_title': 'Resume your workout?',
    'ex_resume_banner_action': 'Resume',
    'ex_dismiss': 'Dismiss',
    'ex_exercises_count': '{count} exercises',
    'ex_minutes_short': '{mins} min',
    'ex_exercise_of': 'Exercise {current} of {total}',
    'ex_rep_of': 'Rep {current} of {total}',
    'ex_get_ready': 'Get Ready',
    'ex_rest': 'Rest',
    'ex_rest_next': 'Up next: {name}',
    'ex_skip_rest': 'Skip',
    'ex_plus_15s': '+15 s',
    'ex_front': 'Front',
    'ex_side': 'Side',
    'ex_steps': 'Steps',
    'ex_muscles': 'Muscles',
    'ex_safety_note': 'Safety Note',
    'ex_safety_disclaimer_title': 'Before you begin',
    'ex_safety_disclaimer_body': 'This is not medical advice. Stop if you feel pain or dizziness.',
    'ex_safety_acknowledge': 'Got it',
    'ex_reps_label': 'Reps',
    'ex_hold_seconds_label': 'Hold seconds',
    'ex_rest_seconds_label': 'Rest length',
    'ex_end_confirm_title': 'End workout?',
    'ex_end_confirm_body': 'Progress after 60 seconds of active movement will be saved to your log.',
    'ex_end_confirm_yes': 'End',
    'ex_summary_title': 'Workout Complete!',
    'ex_summary_active_time': 'Active time',
    'ex_summary_exercises_done': 'Exercises done',
    'ex_summary_calories': 'Est. calories',
    'ex_summary_weight_prompt': 'Add your weight to estimate calories burned',
    'ex_summary_weight_skip': 'Skip',
    'ex_summary_weight_save': 'Calculate',
    'ex_trainer_gender_title': 'Choose your trainer',
    'ex_trainer_female': 'Female',
    'ex_trainer_male': 'Male',
    'ex_difficulty_beginner': 'Beginner',
    'ex_difficulty_intermediate': 'Intermediate',
    'ex_difficulty_advanced': 'Advanced',
    'ex_cat_warm_up': 'Warm-up',
    'ex_cat_full_body': 'Full body',
    'ex_cat_cardio': 'Cardio',
    'ex_cat_upper_body': 'Upper body',
    'ex_cat_lower_body': 'Lower body',
    'ex_cat_core': 'Core',
    'ex_cat_yoga': 'Yoga',
    'ex_cat_stretching': 'Stretching',
    'ex_march_in_place': 'March in place',
    'ex_arm_circles': 'Arm circles',
    'ex_hip_circles': 'Hip circles',
    'ex_squat_to_reach': 'Squat to reach',
    'ex_burpee_no_jump': 'Burpee (no jump)',
    'ex_inchworm': 'Inchworm',
    'ex_jumping_jack': 'Jumping jack',
    'ex_high_knees': 'High knees',
    'ex_butt_kicks': 'Butt kicks',
    'ex_push_up': 'Push-up',
    'ex_knee_push_up': 'Knee push-up',
    'ex_pike_push_up': 'Pike push-up',
    'ex_squat': 'Squat',
    'ex_reverse_lunge': 'Reverse lunge',
    'ex_glute_bridge': 'Glute bridge',
    'ex_plank': 'Plank',
    'ex_crunch': 'Crunch',
    'ex_dead_bug': 'Dead bug',
    'ex_mountain_pose': 'Mountain pose',
    'ex_downward_dog': 'Downward dog',
    'ex_childs_pose': "Child's pose",
    'ex_hamstring_stretch': 'Hamstring stretch',
    'ex_quad_stretch': 'Quad stretch',
    'ex_shoulder_stretch': 'Shoulder stretch',
    'ex_phase_march_left': 'Lift your left knee smoothly and swing your right arm.',
    'ex_phase_march_right': 'Lift your right knee smoothly and swing your left arm.',
    'ex_phase_arm_circles_fwd': 'Circle both arms forward with relaxed shoulders.',
    'ex_phase_arm_circles_back': 'Reverse and circle both arms backward gently.',
    'ex_phase_hip_circles_cw': 'Draw slow, wide circles with your hips clockwise.',
    'ex_phase_hip_circles_ccw': 'Draw slow, wide circles with your hips counter-clockwise.',
    'ex_phase_squat_lower': 'Hinge back and lower into a comfortable squat.',
    'ex_phase_squat_reach': 'Drive up through your heels and reach arms overhead.',
    'ex_phase_squat_hold': 'Pause briefly at the bottom with chest lifted.',
    'ex_phase_squat_rise': 'Stand up smoothly, squeezing your glutes at the top.',
    'ex_phase_burpee_down': 'Squat down and place both hands firmly on the floor.',
    'ex_phase_burpee_plank': 'Step feet back into a strong, straight plank.',
    'ex_phase_burpee_stand': 'Step feet forward and stand tall with control.',
    'ex_phase_inchworm_walk_out': 'Fold forward and walk hands out to a plank.',
    'ex_phase_inchworm_hold': 'Brace your core steadily for a moment.',
    'ex_phase_inchworm_walk_in': 'Walk hands back toward your feet and stand up.',
    'ex_phase_jj_out': 'Jump feet wide and raise arms overhead.',
    'ex_phase_jj_in': 'Jump feet back together and lower arms to your sides.',
    'ex_phase_hk_left': 'Drive your left knee up to hip height.',
    'ex_phase_hk_right': 'Drive your right knee up to hip height.',
    'ex_phase_bk_left': 'Bring your left heel gently toward your glute.',
    'ex_phase_bk_right': 'Bring your right heel gently toward your glute.',
    'ex_phase_pushup_lower': 'Lower your chest slowly, keeping elbows at 45 degrees.',
    'ex_phase_pushup_hold': 'Hover just above the floor with a braced core.',
    'ex_phase_pushup_push': 'Press firmly back up to the starting position.',
    'ex_phase_pike_lower': 'Lower the crown of your head slowly toward the floor.',
    'ex_phase_pike_push': 'Press back up smoothly with hips lifted high.',
    'ex_phase_lunge_step_back': 'Step one foot back and lower both knees gently.',
    'ex_phase_lunge_return': 'Press through your front heel to stand tall.',
    'ex_phase_bridge_lift': 'Lift your hips upward until knees to shoulders align.',
    'ex_phase_bridge_squeeze': 'Squeeze your glutes gently at the top.',
    'ex_phase_bridge_lower': 'Lower your hips back down with control.',
    'ex_phase_plank_hold': 'Keep your spine neutral and breathe steadily.',
    'ex_phase_crunch_up': 'Lift shoulder blades gently off the mat.',
    'ex_phase_crunch_down': 'Lower back down slowly without pulling your neck.',
    'ex_phase_dead_bug_extend': 'Extend opposite arm and leg while keeping back flat.',
    'ex_phase_dead_bug_return': 'Return smoothly to center and switch sides.',
    'ex_phase_mountain_breathe': 'Stand tall, ground your feet, and breathe deeply.',
    'ex_phase_downdog_hold': 'Press hips high and relax your neck between arms.',
    'ex_phase_child_breathe': 'Rest hips toward heels and breathe slowly.',
    'ex_phase_stretch_hold': 'Hold gently without bouncing and breathe steadily.',
    'ex_safety_general': 'Move at a comfortable pace and keep your spine neutral.',
    'ex_safety_march': 'Land softly on the balls of your feet.',
    'ex_safety_arm_circles': 'Keep circles small if you feel shoulder tightness.',
    'ex_safety_hip_circles': 'Keep a slight bend in your knees for stability.',
    'ex_safety_squat': 'Keep knees aligned over toes and chest lifted.',
    'ex_safety_burpee': 'Keep your lower back flat in the plank position.',
    'ex_safety_inchworm': 'Bend your knees slightly if hamstrings feel tight.',
    'ex_safety_jumping_jack': 'Step side-to-side instead of jumping for low impact.',
    'ex_safety_high_knees': 'March quickly if jumping causes discomfort.',
    'ex_safety_butt_kicks': 'Keep an upright posture and land softly.',
    'ex_safety_push_up': 'Keep your body in a straight line without sagging hips.',
    'ex_safety_pike_push_up': 'Avoid rushing; stop if wrists or shoulders hurt.',
    'ex_safety_lunge': 'Keep your front knee above your ankle.',
    'ex_safety_bridge': 'Avoid over-arching your lower back at the top.',
    'ex_safety_plank': 'Drop to your knees if your lower back starts to sag.',
    'ex_safety_crunch': 'Support your head lightly without pulling your neck.',
    'ex_safety_dead_bug': 'Press your lower back gently into the floor.',
    'ex_safety_yoga': 'Never force a pose; move only within a comfortable range.',
    'ex_safety_stretch': 'Stretch to gentle tension only, never sharp pain.',
    'ex_cat_back_posture': 'Back and posture',
    'ex_cat_office_desk': 'Office and desk',
    'ex_cat_balance_mobility': 'Balance and mobility',
    'ex_p1_march_in_place': 'Lift your left knee to hip height and swing your right arm forward.',
    'ex_p2_march_in_place': 'Lower your left foot and lift your right knee with your left arm forward.',
    'ex_p1_arm_circles': 'Extend both arms out to your sides and circle both arms forward.',
    'ex_p2_arm_circles': 'Keep both shoulders down and circle both arms backward.',
    'ex_p1_hip_circles': 'Place both hands on your hips and push your hips slowly clockwise.',
    'ex_p2_hip_circles': 'Reverse direction and circle your hips counter-clockwise.',
    'ex_shoulder_rolls': 'Shoulder rolls',
    'ex_p1_shoulder_rolls': 'Lift both shoulders up toward your ears and roll them backward.',
    'ex_p2_shoulder_rolls': 'Drop both shoulder blades down and repeat forward.',
    'ex_torso_twists': 'Torso twists',
    'ex_p1_torso_twists': 'Keep both feet planted and rotate your torso and shoulders to the left.',
    'ex_p2_torso_twists': 'Return through center and rotate your torso and shoulders to the right.',
    'ex_leg_swings': 'Leg swings',
    'ex_p1_leg_swings': 'Balance on your right leg and swing your left leg forward and back.',
    'ex_p2_leg_swings': 'Switch sides: balance on your left leg and swing your right leg.',
    'ex_ankle_rotations': 'Ankle rotations',
    'ex_p1_ankle_rotations': 'Hold ankle rotations steadily with calm breathing.',
    'ex_p2_ankle_rotations': 'Maintain good posture and keep your core gently engaged.',
    'ex_wrist_warm_up': 'Wrist circles',
    'ex_p1_wrist_warm_up': 'Hold wrist circles steadily with calm breathing.',
    'ex_p2_wrist_warm_up': 'Maintain good posture and keep your core gently engaged.',
    'ex_knee_hugs': 'Standing knee hugs',
    'ex_p1_knee_hugs': 'Move into standing knee hugs smoothly with control.',
    'ex_p2_knee_hugs': 'Return slowly to the starting position and repeat.',
    'ex_side_step_reach': 'Side step and reach',
    'ex_p1_side_step_reach': 'Hold side step and reach steadily with calm breathing.',
    'ex_p2_side_step_reach': 'Maintain good posture and keep your core gently engaged.',
    'ex_p1_jumping_jack': 'Jump both feet wide apart and raise both arms overhead.',
    'ex_p2_jumping_jack': 'Jump both feet back together and lower both arms to your sides.',
    'ex_p1_high_knees': 'Drive your left knee sharply toward your chest while swinging your right arm.',
    'ex_p2_high_knees': 'Switch quickly: drive your right knee up while swinging your left arm.',
    'ex_p1_butt_kicks': 'Flick your left heel up toward your left glute while keeping your left knee down.',
    'ex_p2_butt_kicks': 'Switch quickly and flick your right heel toward your right glute.',
    'ex_skater_hops': 'Skater steps',
    'ex_p1_skater_hops': 'Hold skater steps steadily with calm breathing.',
    'ex_p2_skater_hops': 'Maintain good posture and keep your core gently engaged.',
    'ex_mountain_climbers': 'Mountain climbers',
    'ex_p1_mountain_climbers': 'Hold plank on both hands and drive your left knee toward your chest.',
    'ex_p2_mountain_climbers': 'Switch legs rapidly and drive your right knee toward your chest.',
    'ex_fast_feet': 'Fast feet',
    'ex_p1_fast_feet': 'Lower both hips slightly and tap your left and right feet quickly in place.',
    'ex_p2_fast_feet': 'Keep both arms bent and pump your left and right arms fast.',
    'ex_shadow_boxing': 'Shadow boxing',
    'ex_p1_shadow_boxing': 'Punch your left fist straight forward while guarding your chin with your right hand.',
    'ex_p2_shadow_boxing': 'Retract your left arm and punch your right fist straight forward.',
    'ex_jog_in_place': 'Jog in place',
    'ex_p1_jog_in_place': 'Hold jog in place steadily with calm breathing.',
    'ex_p2_jog_in_place': 'Maintain good posture and keep your core gently engaged.',
    'ex_step_jacks': 'Low-impact step jacks',
    'ex_p1_step_jacks': 'Step your left foot out to the side and raise both arms overhead.',
    'ex_p2_step_jacks': 'Bring your left foot in, lower both arms, then step your right foot out.',
    'ex_cross_jacks': 'Cross jacks',
    'ex_p1_cross_jacks': 'Hold cross jacks steadily with calm breathing.',
    'ex_p2_cross_jacks': 'Maintain good posture and keep your core gently engaged.',
    'ex_p1_burpee_no_jump': 'Move into burpee (no jump) smoothly with control.',
    'ex_p2_burpee_no_jump': 'Return slowly to the starting position and repeat.',
    'ex_p1_inchworm': 'Fold forward and walk both hands out on the floor until both shoulders are over wrists.',
    'ex_p2_inchworm': 'Walk both hands back toward both feet and stand upright.',
    'ex_p1_squat_to_reach': 'Bend both knees and hips to lower into a squat with both heels flat.',
    'ex_p2_squat_to_reach': 'Drive up through both heels and reach both arms overhead.',
    'ex_bear_crawl_hold': 'Bear hold',
    'ex_p1_bear_crawl_hold': 'Hold bear hold steadily with calm breathing.',
    'ex_p2_bear_crawl_hold': 'Maintain good posture and keep your core gently engaged.',
    'ex_squat_to_calf_raise': 'Squat to calf raise',
    'ex_p1_squat_to_calf_raise': 'Move into squat to calf raise smoothly with control.',
    'ex_p2_squat_to_calf_raise': 'Return slowly to the starting position and repeat.',
    'ex_lunge_with_twist': 'Reverse lunge with twist',
    'ex_p1_lunge_with_twist': 'Step back with your left leg and twist your torso to the right.',
    'ex_p2_lunge_with_twist': 'Stand up, step back with your right leg, and twist your torso to the left.',
    'ex_plank_to_down_dog': 'Plank to downward dog',
    'ex_p1_plank_to_down_dog': 'Move into plank to downward dog smoothly with control.',
    'ex_p2_plank_to_down_dog': 'Return slowly to the starting position and repeat.',
    'ex_sumo_squat_reach': 'Sumo squat overhead reach',
    'ex_p1_sumo_squat_reach': 'Move into sumo squat overhead reach smoothly with control.',
    'ex_p2_sumo_squat_reach': 'Return slowly to the starting position and repeat.',
    'ex_walkout_shoulder_tap': 'Walkout to shoulder tap',
    'ex_p1_walkout_shoulder_tap': 'Move into walkout to shoulder tap smoothly with control.',
    'ex_p2_walkout_shoulder_tap': 'Return slowly to the starting position and repeat.',
    'ex_p1_push_up': 'Bend both elbows at 45 degrees and lower your chest toward the floor.',
    'ex_p2_push_up': 'Press through both palms to straighten both arms back to plank.',
    'ex_chair_triceps_dip': 'Chair triceps dip',
    'ex_p1_chair_triceps_dip': 'Place both hands on the chair edge and bend both elbows to lower your hips.',
    'ex_p2_chair_triceps_dip': 'Press through both palms to lift your hips back up.',
    'ex_p1_knee_push_up': 'Keep both knees on the mat and bend both elbows to lower your chest.',
    'ex_p2_knee_push_up': 'Push through both palms to extend both arms cleanly.',
    'ex_p1_pike_push_up': 'Lift both hips high and bend both elbows to lower your head toward the floor.',
    'ex_p2_pike_push_up': 'Press through both hands to push both shoulders back up.',
    'ex_diamond_push_up': 'Wide-to-close push-up',
    'ex_p1_diamond_push_up': 'Bring both thumbs and index fingers together and lower your chest down.',
    'ex_p2_diamond_push_up': 'Push through both hands to extend both triceps.',
    'ex_incline_push_up': 'Incline push-up',
    'ex_p1_incline_push_up': 'Move into incline push-up smoothly with control.',
    'ex_p2_incline_push_up': 'Return slowly to the starting position and repeat.',
    'ex_arm_pulses': 'Extended arm pulses',
    'ex_p1_arm_pulses': 'Hold extended arm pulses steadily with calm breathing.',
    'ex_p2_arm_pulses': 'Maintain good posture and keep your core gently engaged.',
    'ex_plank_shoulder_tap': 'Plank shoulder taps',
    'ex_p1_plank_shoulder_tap': 'Hold plank on your right hand and tap your left hand to your right shoulder.',
    'ex_p2_plank_shoulder_tap': 'Place your left hand down and tap your right hand to your left shoulder.',
    'ex_triceps_extension_bw': 'Wall triceps press',
    'ex_p1_triceps_extension_bw': 'Move into wall triceps press smoothly with control.',
    'ex_p2_triceps_extension_bw': 'Return slowly to the starting position and repeat.',
    'ex_shadow_punches': 'Overhead arm presses',
    'ex_p1_shadow_punches': 'Move into overhead arm presses smoothly with control.',
    'ex_p2_shadow_punches': 'Return slowly to the starting position and repeat.',
    'ex_superman': 'Superman',
    'ex_p1_superman': 'Lie face down and lift both arms and both legs off the mat together.',
    'ex_p2_superman': 'Pause at the top and lower both arms and both legs slowly.',
    'ex_wall_angel': 'Wall angel',
    'ex_p1_wall_angel': 'Slide both elbows and backs of both hands up the wall.',
    'ex_p2_wall_angel': 'Lower both elbows slowly down toward your ribs.',
    'ex_prone_y_raise': 'Prone Y raise',
    'ex_p1_prone_y_raise': 'Raise both arms diagonally forward into a Y shape with thumbs pointing up.',
    'ex_p2_prone_y_raise': 'Lower both arms gently back toward the mat.',
    'ex_prone_t_raise': 'Prone T raise',
    'ex_p1_prone_t_raise': 'Lift both arms straight out to your sides squeezing both shoulder blades.',
    'ex_p2_prone_t_raise': 'Lower both arms back down slowly.',
    'ex_cat_cow': 'Cat-cow spine flow',
    'ex_p1_cat_cow': 'Inhale, drop your belly toward the mat, and lift your chest and tailbone.',
    'ex_p2_cat_cow': 'Exhale, press both palms down, and round your spine toward the ceiling.',
    'ex_bird_dog': 'Bird dog',
    'ex_p1_bird_dog': 'Extend your left arm forward and kick your right leg straight back.',
    'ex_p2_bird_dog': 'Return both limbs to the mat, then extend your right arm and left leg.',
    'ex_chin_tucks': 'Posture chin tucks',
    'ex_p1_chin_tucks': 'Move into posture chin tucks smoothly with control.',
    'ex_p2_chin_tucks': 'Return slowly to the starting position and repeat.',
    'ex_scapular_squeeze': 'Shoulder blade squeezes',
    'ex_p1_scapular_squeeze': 'Move into shoulder blade squeezes smoothly with control.',
    'ex_p2_scapular_squeeze': 'Return slowly to the starting position and repeat.',
    'ex_p1_plank': 'Hold your forearms on the mat with both legs straight and core braced.',
    'ex_p2_plank': 'Keep your neck neutral and breathe steadily through your nose.',
    'ex_p1_crunch': 'Lift your head and both shoulder blades gently off the mat.',
    'ex_p2_crunch': 'Lower your upper back down slowly without pulling your neck.',
    'ex_p1_dead_bug': 'Extend your left arm overhead and straighten your right leg toward the floor.',
    'ex_p2_dead_bug': 'Return to center, then extend your right arm and your left leg.',
    'ex_side_plank_left': 'Side plank (left)',
    'ex_p1_side_plank_left': 'Hold side plank (left) steadily with calm breathing.',
    'ex_p2_side_plank_left': 'Maintain good posture and keep your core gently engaged.',
    'ex_side_plank_right': 'Side plank (right)',
    'ex_p1_side_plank_right': 'Hold side plank (right) steadily with calm breathing.',
    'ex_p2_side_plank_right': 'Maintain good posture and keep your core gently engaged.',
    'ex_bicycle_crunch': 'Bicycle crunch',
    'ex_p1_bicycle_crunch': 'Bring your left elbow toward your right knee while extending your left leg.',
    'ex_p2_bicycle_crunch': 'Switch sides: bring your right elbow toward your left knee.',
    'ex_heel_touches': 'Heel touches',
    'ex_p1_heel_touches': 'Move into heel touches smoothly with control.',
    'ex_p2_heel_touches': 'Return slowly to the starting position and repeat.',
    'ex_leg_raises': 'Lying leg raises',
    'ex_p1_leg_raises': 'Move into lying leg raises smoothly with control.',
    'ex_p2_leg_raises': 'Return slowly to the starting position and repeat.',
    'ex_flutter_kicks': 'Flutter kicks',
    'ex_p1_flutter_kicks': 'Hover both legs off the mat and kick your left leg up as your right leg lowers.',
    'ex_p2_flutter_kicks': 'Alternate smoothly, lifting your right leg as your left leg lowers.',
    'ex_russian_twist_bw': 'Seated Russian twist',
    'ex_p1_russian_twist_bw': 'Move into seated russian twist smoothly with control.',
    'ex_p2_russian_twist_bw': 'Return slowly to the starting position and repeat.',
    'ex_hollow_hold': 'Hollow body hold',
    'ex_p1_hollow_hold': 'Press your lower back into the mat and hover both shoulders and both legs.',
    'ex_p2_hollow_hold': 'Reach both arms straight overhead and breathe steadily.',
    'ex_reverse_crunch': 'Reverse crunch',
    'ex_p1_reverse_crunch': 'Curl your tailbone and both knees gently toward your chest.',
    'ex_p2_reverse_crunch': 'Lower both feet slowly back toward the mat with control.',
    'ex_plank_hip_dips': 'Plank hip dips',
    'ex_p1_plank_hip_dips': 'Move into plank hip dips smoothly with control.',
    'ex_p2_plank_hip_dips': 'Return slowly to the starting position and repeat.',
    'ex_toe_reaches': 'Lying toe reaches',
    'ex_p1_toe_reaches': 'Move into lying toe reaches smoothly with control.',
    'ex_p2_toe_reaches': 'Return slowly to the starting position and repeat.',
    'ex_p1_squat': 'Bend both knees and sit both hips back keeping both heels planted.',
    'ex_p2_squat': 'Drive through both heels to stand tall and squeeze both glutes.',
    'ex_p1_reverse_lunge': 'Step back with your left leg and lower both knees gently toward the floor.',
    'ex_p2_reverse_lunge': 'Push through your right heel to stand, then step back with your right leg.',
    'ex_p1_glute_bridge': 'Press through both heels to lift both hips until knees and shoulders align.',
    'ex_p2_glute_bridge': 'Squeeze both glutes at the top, then lower your hips slowly.',
    'ex_sumo_squat': 'Sumo squat',
    'ex_p1_sumo_squat': 'Stand wide with toes out and bend both knees outward.',
    'ex_p2_sumo_squat': 'Press through both heels to return upright.',
    'ex_wall_sit': 'Wall sit',
    'ex_p1_wall_sit': 'Keep your back flat against the wall with both knees bent at 90 degrees.',
    'ex_p2_wall_sit': 'Hold steady pressing through both heels.',
    'ex_forward_lunge': 'Forward lunge',
    'ex_p1_forward_lunge': 'Step forward with your left leg and lower both knees with control.',
    'ex_p2_forward_lunge': 'Push through your left heel back to start, then step forward with your right leg.',
    'ex_side_lunge': 'Side lunge',
    'ex_p1_side_lunge': 'Step your left leg wide to the side and bend your left knee keeping your right leg straight.',
    'ex_p2_side_lunge': 'Push through your left foot to stand, then step wide with your right leg.',
    'ex_calf_raises': 'Standing calf raises',
    'ex_p1_calf_raises': 'Move into standing calf raises smoothly with control.',
    'ex_p2_calf_raises': 'Return slowly to the starting position and repeat.',
    'ex_single_leg_bridge': 'Single-leg glute bridge',
    'ex_p1_single_leg_bridge': 'Move into single-leg glute bridge smoothly with control.',
    'ex_p2_single_leg_bridge': 'Return slowly to the starting position and repeat.',
    'ex_donkey_kicks': 'Donkey kicks',
    'ex_p1_donkey_kicks': 'Move into donkey kicks smoothly with control.',
    'ex_p2_donkey_kicks': 'Return slowly to the starting position and repeat.',
    'ex_fire_hydrant': 'Fire hydrant',
    'ex_p1_fire_hydrant': 'Lift your bent left knee straight out to the left side.',
    'ex_p2_fire_hydrant': 'Lower your left knee down, then lift your right knee out to the right side.',
    'ex_step_back_pulse': 'Squat pulses',
    'ex_p1_step_back_pulse': 'Hold squat pulses steadily with calm breathing.',
    'ex_p2_step_back_pulse': 'Maintain good posture and keep your core gently engaged.',
    'ex_good_morning_bw': 'Bodyweight good morning',
    'ex_p1_good_morning_bw': 'Move into bodyweight good morning smoothly with control.',
    'ex_p2_good_morning_bw': 'Return slowly to the starting position and repeat.',
    'ex_p1_mountain_pose': 'Ground both feet firmly, lengthen your spine, and relax both shoulders.',
    'ex_p2_mountain_pose': 'Inhale deeply lifting your chest and exhale calmly.',
    'ex_surya_namaskar': 'Surya Namaskar flow',
    'ex_p1_surya_namaskar': 'Reach both arms overhead, fold forward, then step your left leg back to lunge.',
    'ex_p2_surya_namaskar': 'Flow through plank, cobra, and downward dog, then step forward to stand.',
    'ex_p1_downward_dog': 'Press both palms into the mat and lift both hips high into an inverted V.',
    'ex_p2_downward_dog': 'Relax your neck and gently draw both heels toward the mat.',
    'ex_p1_childs_pose': 'Rest your hips toward both heels and extend both arms forward on the mat.',
    'ex_p2_childs_pose': 'Let your forehead rest softly and breathe into your lower back.',
    'ex_tree_pose': 'Vrikshasana (Tree pose)',
    'ex_p1_tree_pose': 'Balance on your left leg and place your right foot on your left calf or inner thigh.',
    'ex_p2_tree_pose': 'Bring both palms together at your chest, then switch legs next set.',
    'ex_warrior_one': 'Warrior I (Virabhadrasana I)',
    'ex_p1_warrior_one': 'Step your left foot forward bending your left knee, keep your right leg straight back.',
    'ex_p2_warrior_one': 'Raise both arms overhead and square your hips forward.',
    'ex_warrior_two': 'Warrior II (Virabhadrasana II)',
    'ex_p1_warrior_two': 'Keep your left knee bent forward and extend your left arm forward and right arm back.',
    'ex_p2_warrior_two': 'Look over your left fingertips and keep both shoulders relaxed.',
    'ex_cobra_pose': 'Bhujangasana (Cobra pose)',
    'ex_p1_cobra_pose': 'Place both hands under your shoulders and gently lift your chest off the mat.',
    'ex_p2_cobra_pose': 'Keep both hips grounded and both elbows slightly bent.',
    'ex_bridge_pose': 'Setu Bandhasana (Bridge pose)',
    'ex_p1_bridge_pose': 'Hold setu bandhasana (bridge pose) steadily with calm breathing.',
    'ex_p2_bridge_pose': 'Maintain good posture and keep your core gently engaged.',
    'ex_triangle_pose': 'Trikonasana (Triangle pose)',
    'ex_p1_triangle_pose': 'Reach your left hand down toward your left shin and lift your right arm straight up.',
    'ex_p2_triangle_pose': 'Keep both legs straight and open your chest sideways.',
    'ex_seated_forward_fold': 'Paschimottanasana fold',
    'ex_p1_seated_forward_fold': 'Hold paschimottanasana fold steadily with calm breathing.',
    'ex_p2_seated_forward_fold': 'Maintain good posture and keep your core gently engaged.',
    'ex_chair_pose': 'Utkatasana (Chair pose)',
    'ex_p1_chair_pose': 'Sit both hips back bending both knees while raising both arms overhead.',
    'ex_p2_chair_pose': 'Keep your chest lifted and weight on both heels.',
    'ex_corpse_pose': 'Savasana breathing',
    'ex_p1_corpse_pose': 'Lie flat on your back with both arms resting open at your sides.',
    'ex_p2_corpse_pose': 'Close your eyes gently and relax your jaw, shoulders, and both legs.',
    'ex_p1_hamstring_stretch': 'Hold hamstring stretch steadily with calm breathing.',
    'ex_p2_hamstring_stretch': 'Maintain good posture and keep your core gently engaged.',
    'ex_calf_stretch': 'Calf stretch',
    'ex_p1_calf_stretch': 'Step your left leg back keeping your left heel flat and bend your right knee.',
    'ex_p2_calf_stretch': 'Hold steadily, then step your right leg back to stretch your right calf.',
    'ex_p1_quad_stretch': 'Hold quad stretch steadily with calm breathing.',
    'ex_p2_quad_stretch': 'Maintain good posture and keep your core gently engaged.',
    'ex_p1_shoulder_stretch': 'Hold shoulder stretch steadily with calm breathing.',
    'ex_p2_shoulder_stretch': 'Maintain good posture and keep your core gently engaged.',
    'ex_triceps_stretch': 'Overhead triceps stretch',
    'ex_p1_triceps_stretch': 'Hold overhead triceps stretch steadily with calm breathing.',
    'ex_p2_triceps_stretch': 'Maintain good posture and keep your core gently engaged.',
    'ex_chest_opener': 'Chest opener stretch',
    'ex_p1_chest_opener': 'Clasp both hands behind your lower back and draw both shoulders back.',
    'ex_p2_chest_opener': 'Lift your chest slightly and breathe slowly.',
    'ex_hip_flexor_stretch': 'Kneeling hip flexor stretch',
    'ex_p1_hip_flexor_stretch': 'Kneel on your left knee with your right foot flat forward and shift hips gently ahead.',
    'ex_p2_hip_flexor_stretch': 'Switch sides and kneel on your right knee.',
    'ex_butterfly_stretch': 'Butterfly inner thigh stretch',
    'ex_p1_butterfly_stretch': 'Sit tall with both soles pressed together and let both knees fall gently outward.',
    'ex_p2_butterfly_stretch': 'Hinge forward slightly with a straight spine.',
    'ex_figure_four_stretch': 'Figure-4 glute stretch',
    'ex_p1_figure_four_stretch': 'Lie on your back, cross your left ankle over your right knee, and draw your right thigh in.',
    'ex_p2_figure_four_stretch': 'Switch sides crossing your right ankle over your left knee.',
    'ex_side_bend_stretch': 'Standing side bend stretch',
    'ex_p1_side_bend_stretch': 'Raise your left arm overhead and lean your torso gently to the right.',
    'ex_p2_side_bend_stretch': 'Return to center, raise your right arm, and lean to the left.',
    'ex_neck_side_stretch': 'Gentle neck side stretch',
    'ex_p1_neck_side_stretch': 'Hold gentle neck side stretch steadily with calm breathing.',
    'ex_p2_neck_side_stretch': 'Maintain good posture and keep your core gently engaged.',
    'ex_wrist_flexor_stretch': 'Forearm and wrist stretch',
    'ex_p1_wrist_flexor_stretch': 'Hold forearm and wrist stretch steadily with calm breathing.',
    'ex_p2_wrist_flexor_stretch': 'Maintain good posture and keep your core gently engaged.',
    'ex_sit_to_stand': 'Sit-to-stand',
    'ex_p1_sit_to_stand': 'Lean your chest slightly forward and press through both heels to stand from the chair.',
    'ex_p2_sit_to_stand': 'Lower your hips back down to the chair with control.',
    'ex_desk_push_up': 'Desk push-up',
    'ex_p1_desk_push_up': 'Place both hands firmly on the desk edge and bend both elbows to lower your chest.',
    'ex_p2_desk_push_up': 'Press through both palms to straighten both arms.',
    'ex_seated_march': 'Seated knee march',
    'ex_p1_seated_march': 'Sit tall and lift your left knee upward off the chair.',
    'ex_p2_seated_march': 'Lower your left foot and lift your right knee upward.',
    'ex_seated_spinal_twist': 'Seated spinal twist',
    'ex_p1_seated_spinal_twist': 'Place your right hand on your left knee and rotate your torso left.',
    'ex_p2_seated_spinal_twist': 'Place your left hand on your right knee and rotate your torso right.',
    'ex_desk_calf_raise': 'Desk calf raises',
    'ex_p1_desk_calf_raise': 'Move into desk calf raises smoothly with control.',
    'ex_p2_desk_calf_raise': 'Return slowly to the starting position and repeat.',
    'ex_seated_chest_open': 'Seated chest opener',
    'ex_p1_seated_chest_open': 'Hold seated chest opener steadily with calm breathing.',
    'ex_p2_seated_chest_open': 'Maintain good posture and keep your core gently engaged.',
    'ex_seated_neck_release': 'Seated neck release',
    'ex_p1_seated_neck_release': 'Hold seated neck release steadily with calm breathing.',
    'ex_p2_seated_neck_release': 'Maintain good posture and keep your core gently engaged.',
    'ex_seated_leg_extend': 'Seated leg extensions',
    'ex_p1_seated_leg_extend': 'Move into seated leg extensions smoothly with control.',
    'ex_p2_seated_leg_extend': 'Return slowly to the starting position and repeat.',
    'ex_desk_hip_stretch': 'Seated figure-4 stretch',
    'ex_p1_desk_hip_stretch': 'Hold seated figure-4 stretch steadily with calm breathing.',
    'ex_p2_desk_hip_stretch': 'Maintain good posture and keep your core gently engaged.',
    'ex_single_leg_stand': 'Single-leg stand',
    'ex_p1_single_leg_stand': 'Stand tall balancing on your left leg with your right foot lifted off the floor.',
    'ex_p2_single_leg_stand': 'Switch sides and balance steadily on your right leg.',
    'ex_deep_squat_hold': 'Deep squat hold',
    'ex_p1_deep_squat_hold': 'Lower your hips deep between both knees keeping both heels grounded.',
    'ex_p2_deep_squat_hold': 'Press both elbows gently against your inner knees and breathe slowly.',
    'ex_heel_to_toe_walk': 'Heel-to-toe balance walk',
    'ex_p1_heel_to_toe_walk': 'Step your left heel directly in front of your right toes and hold balance.',
    'ex_p2_heel_to_toe_walk': 'Step your right heel directly in front of your left toes.',
    'ex_hip_90_90': '90/90 hip mobility switch',
    'ex_p1_hip_90_90': 'Move into 90/90 hip mobility switch smoothly with control.',
    'ex_p2_hip_90_90': 'Return slowly to the starting position and repeat.',
    'ex_worlds_greatest_stretch': 'Lunge reach opener',
    'ex_p1_worlds_greatest_stretch': 'Step your left foot forward into a deep lunge and rotate your left arm up to the ceiling.',
    'ex_p2_worlds_greatest_stretch': 'Step back and repeat on your right side.',
    'ex_ankle_rocks': 'Knee-to-wall ankle rocks',
    'ex_p1_ankle_rocks': 'Move into knee-to-wall ankle rocks smoothly with control.',
    'ex_p2_ankle_rocks': 'Return slowly to the starting position and repeat.',
    'ex_thoracic_open_book': 'Open-book spine twist',
    'ex_p1_thoracic_open_book': 'Move into open-book spine twist smoothly with control.',
    'ex_p2_thoracic_open_book': 'Return slowly to the starting position and repeat.',
    'ex_tandem_stand_reach': 'Tandem stance arm reach',
    'ex_p1_tandem_stand_reach': 'Hold tandem stance arm reach steadily with calm breathing.',
    'ex_p2_tandem_stand_reach': 'Maintain good posture and keep your core gently engaged.',
    'ex_neck_tilts': 'Neck tilts',
    'ex_p1_neck_tilts': 'Tilt your head gently toward your left shoulder while keeping your right shoulder down.',
    'ex_p2_neck_tilts': 'Return to center and tilt your head toward your right shoulder.',
    'ex_knee_circles': 'Knee circles',
    'ex_p1_knee_circles': 'Place both hands above your knees and circle both knees clockwise.',
    'ex_p2_knee_circles': 'Reverse direction and circle both knees counter-clockwise.',
    'ex_ankle_circles': 'Ankle circles',
    'ex_p1_ankle_circles': 'Lift your left foot off the floor and rotate your left ankle in circles.',
    'ex_p2_ankle_circles': 'Place your left foot down and rotate your right ankle in circles.',
    'ex_seal_jacks': 'Seal jacks',
    'ex_p1_seal_jacks': 'Jump both feet wide and open both arms straight out to your sides.',
    'ex_p2_seal_jacks': 'Jump both feet together and clap both hands straight in front of your chest.',
    'ex_skaters': 'Skaters',
    'ex_p1_skaters': 'Leap sideways onto your left leg and sweep your right leg behind you.',
    'ex_p2_skaters': 'Leap sideways onto your right leg and sweep your left leg behind you.',
    'ex_squat_jacks': 'Squat jacks',
    'ex_p1_squat_jacks': 'Jump both feet wide and bend both knees into a squat.',
    'ex_p2_squat_jacks': 'Jump both feet together and stand tall, squeezing both glutes.',
    'ex_skipping_without_rope': 'Skipping without rope',
    'ex_p1_skipping_without_rope': 'Hop lightly on the balls of both feet while circling both wrists at your sides.',
    'ex_p2_skipping_without_rope': 'Land softly with bent knees and keep both elbows close to your ribs.',
    'ex_step_back_burpee': 'Step-back burpee',
    'ex_p1_step_back_burpee': 'Place both hands on the floor and step your left leg then right leg back to plank.',
    'ex_p2_step_back_burpee': 'Step your left foot then right foot forward and stand tall.',
    'ex_burpee': 'Burpee',
    'ex_p1_burpee': 'Place both hands on the floor and jump both feet back to plank.',
    'ex_p2_burpee': 'Jump both feet forward and explode up with both arms overhead.',
    'ex_squat_thrust': 'Squat thrust',
    'ex_p1_squat_thrust': 'Lower both hands to the floor and kick both feet back into plank.',
    'ex_p2_squat_thrust': 'Jump both feet back beneath your hips into a low squat.',
    'ex_bear_crawl': 'Bear crawl',
    'ex_p1_bear_crawl': 'Hover both knees just above the floor and step your left hand with your right foot forward.',
    'ex_p2_bear_crawl': 'Step your right hand with your left foot forward keeping your back flat.',
    'ex_crab_walk': 'Crab walk',
    'ex_p1_crab_walk': 'Lift your hips using both hands and feet and move your left hand with right foot.',
    'ex_p2_crab_walk': 'Move your right hand with left foot while keeping both shoulders down.',
    'ex_plank_jacks': 'Plank jacks',
    'ex_p1_plank_jacks': 'Hold plank on both hands and jump both feet wide apart.',
    'ex_p2_plank_jacks': 'Jump both feet back together while keeping both hips level.',
    'ex_wall_push_up': 'Wall push-up',
    'ex_p1_wall_push_up': 'Place both palms on the wall and bend both elbows to lean your chest forward.',
    'ex_p2_wall_push_up': 'Press through both hands to push your torso back upright.',
    'ex_wide_push_up': 'Wide push-up',
    'ex_p1_wide_push_up': 'Place both hands wider than shoulders and lower your chest slowly.',
    'ex_p2_wide_push_up': 'Press through both palms to straighten both arms.',
    'ex_decline_push_up': 'Decline push-up',
    'ex_p1_decline_push_up': 'Keep both feet elevated and bend both elbows to lower your upper chest.',
    'ex_p2_decline_push_up': 'Press firmly through both palms back to start.',
    'ex_plank_up_down': 'Plank up-down',
    'ex_p1_plank_up_down': 'Lower onto your left forearm then your right forearm into elbow plank.',
    'ex_p2_plank_up_down': 'Press back up with your left hand then your right hand into high plank.',
    'ex_swimmers': 'Swimmers',
    'ex_p1_swimmers': 'Lift your left arm and your right leg off the mat together.',
    'ex_p2_swimmers': 'Switch smoothly and lift your right arm and your left leg.',
    'ex_reverse_snow_angel': 'Reverse snow angel',
    'ex_p1_reverse_snow_angel': 'Sweep both arms out wide from your thighs toward overhead.',
    'ex_p2_reverse_snow_angel': 'Sweep both arms slowly back down to your thighs.',
    'ex_scapular_push_up': 'Scapular push-up',
    'ex_p1_scapular_push_up': 'Keep both arms straight and let your chest sink between both shoulder blades.',
    'ex_p2_scapular_push_up': 'Press through both palms to round your upper back gently.',
    'ex_good_morning': 'Good morning',
    'ex_p1_good_morning': 'Hinge both hips backward with a flat back until your torso leans forward.',
    'ex_p2_good_morning': 'Squeeze both glutes to stand tall again.',
    'ex_side_plank': 'Side plank',
    'ex_p1_side_plank': 'Stack both feet and lift both hips off the mat supporting on your left forearm.',
    'ex_p2_side_plank': 'Hold steady with your right arm raised or on your hip; switch sides next set.',
    'ex_heel_taps': 'Heel taps',
    'ex_p1_heel_taps': 'Slide your left hand along the mat to tap your left heel.',
    'ex_p2_heel_taps': 'Slide your right hand along the mat to tap your right heel.',
    'ex_sit_up': 'Sit-up',
    'ex_p1_sit_up': 'Curl your torso all the way up toward both bent knees.',
    'ex_p2_sit_up': 'Lower your spine slowly vertebra by vertebra to the mat.',
    'ex_leg_raise': 'Leg raise',
    'ex_p1_leg_raise': 'Keep both legs together and lift both heels straight up to 90 degrees.',
    'ex_p2_leg_raise': 'Lower both legs slowly toward the mat without arching your lower back.',
    'ex_russian_twist': 'Russian twist',
    'ex_p1_russian_twist': 'Lean back slightly and rotate both hands to the left side of your hips.',
    'ex_p2_russian_twist': 'Rotate your torso and both hands smoothly to the right side.',
    'ex_v_up': 'V-up',
    'ex_p1_v_up': 'Lift your torso and both straight legs simultaneously to reach both hands to toes.',
    'ex_p2_v_up': 'Lower your upper back and both legs slowly back to the mat.',
    'ex_jump_squat': 'Jump squat',
    'ex_p1_jump_squat': 'Lower into a squat bending both knees, then jump upward with both legs.',
    'ex_p2_jump_squat': 'Land softly on both feet and absorb into the next squat.',
    'ex_curtsy_lunge': 'Curtsy lunge',
    'ex_p1_curtsy_lunge': 'Step your left leg diagonally behind your right leg and bend both knees.',
    'ex_p2_curtsy_lunge': 'Stand up and step your right leg diagonally behind your left leg.',
    'ex_single_leg_glute_bridge': 'Single-leg glute bridge',
    'ex_p1_single_leg_glute_bridge': 'Lift your left leg off the mat and press through your right heel to raise your hips.',
    'ex_p2_single_leg_glute_bridge': 'Lower gently and switch to your left heel.',
    'ex_donkey_kick': 'Donkey kick',
    'ex_p1_donkey_kick': 'Keep your left knee bent and kick your left sole up toward the ceiling.',
    'ex_p2_donkey_kick': 'Lower your left knee down, then kick your right sole upward.',
    'ex_calf_raise': 'Calf raise',
    'ex_p1_calf_raise': 'Rise up onto the balls of both feet lifting both heels high.',
    'ex_p2_calf_raise': 'Lower both heels slowly back to the floor.',
    'ex_boat_pose': 'Boat (Navasana)',
    'ex_p1_boat_pose': 'Balance on your sit bones lifting both shins parallel to the floor.',
    'ex_p2_boat_pose': 'Extend both arms forward alongside your knees with a tall spine.',
    'ex_standing_hamstring_stretch': 'Standing hamstring stretch',
    'ex_p1_standing_hamstring_stretch': 'Extend your left heel forward with toes up and hinge forward keeping your back flat.',
    'ex_p2_standing_hamstring_stretch': 'Feel the stretch behind your left thigh, then switch to your right leg.',
    'ex_standing_quad_stretch': 'Standing quad stretch',
    'ex_p1_standing_quad_stretch': 'Balance on your left leg and pull your right heel gently toward your right glute.',
    'ex_p2_standing_quad_stretch': 'Keep both knees together, then switch to your left heel.',
    'ex_cross_body_shoulder_stretch': 'Cross-body shoulder stretch',
    'ex_p1_cross_body_shoulder_stretch': 'Draw your left arm straight across your chest using your right forearm.',
    'ex_p2_cross_body_shoulder_stretch': 'Release gently and draw your right arm across your chest.',
    'ex_overhead_triceps_stretch': 'Overhead triceps stretch',
    'ex_p1_overhead_triceps_stretch': 'Bend your left elbow behind your head and gently press it with your right hand.',
    'ex_p2_overhead_triceps_stretch': 'Switch sides and bend your right elbow behind your head.',
    'ex_knees_to_chest': 'Knees-to-chest',
    'ex_p1_knees_to_chest': 'Lie on your back and hug both knees softly into your chest with both arms.',
    'ex_p2_knees_to_chest': 'Rock gently side to side to relax your lower back.',
    'ex_lying_spinal_twist': 'Lying spinal twist',
    'ex_p1_lying_spinal_twist': 'Drop both bent knees gently to your left side while turning your head right.',
    'ex_p2_lying_spinal_twist': 'Return to center and drop both knees to your right side.',
    'ex_seated_leg_extension': 'Seated leg extension',
    'ex_p1_seated_leg_extension': 'Straighten your left leg out in front of you squeezing your left quad.',
    'ex_p2_seated_leg_extension': 'Lower your left foot, then straighten your right leg.',
    'ex_seated_neck_stretch': 'Seated neck stretch',
    'ex_p1_seated_neck_stretch': 'Tilt your right ear gently toward your right shoulder keeping your left shoulder relaxed.',
    'ex_p2_seated_neck_stretch': 'Switch sides tilting your left ear toward your left shoulder.',
    'ex_seated_cat_cow': 'Seated cat-cow',
    'ex_p1_seated_cat_cow': 'Inhale, arch your upper back forward, and open both shoulders wide.',
    'ex_p2_seated_cat_cow': 'Exhale and gently round your spine backward.',
    'ex_shoulder_shrug': 'Shoulder shrug',
    'ex_p1_shoulder_shrug': 'Lift both shoulders straight up toward your ears.',
    'ex_p2_shoulder_shrug': 'Exhale and drop both shoulders slowly down.',
    'ex_wrist_circles': 'Wrist circles',
    'ex_p1_wrist_circles': 'Extend both forearms forward and rotate both wrists clockwise.',
    'ex_p2_wrist_circles': 'Reverse direction and rotate both wrists counter-clockwise.',
    'ex_knee_raise_hold': 'Knee raise hold',
    'ex_p1_knee_raise_hold': 'Balance on your right leg and hold your left knee lifted at hip height.',
    'ex_p2_knee_raise_hold': 'Lower softly and hold your right knee lifted.',
    'ex_single_leg_reach': 'Single-leg reach',
    'ex_p1_single_leg_reach': 'Balance on your left leg and reach your right hand forward as your right leg extends back.',
    'ex_p2_single_leg_reach': 'Return upright, then switch to balance on your right leg.',
    'ex_hip_90_90_switch': '90/90 hip switch',
    'ex_p1_hip_90_90_switch': 'Sit with both knees bent at 90 degrees leaning left.',
    'ex_p2_hip_90_90_switch': 'Pivot both knees smoothly across center to face right.',
    'ex_open_book_rotation': 'Open book rotation',
    'ex_p1_open_book_rotation': 'Lie on your left side and sweep your right arm across your chest to the floor on your right.',
    'ex_p2_open_book_rotation': 'Close back to start, then switch to lie on your right side.',
    'ex_animation_coming_soon': 'Animation coming soon',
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

  static Future<String> _loadAssetString(String assetPath) async {
    final data = await rootBundle.load(assetPath);
    final rawBytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    final bytes = (rawBytes.length >= 2 && rawBytes[0] == 0x1f && rawBytes[1] == 0x8b)
        ? gzip.decode(rawBytes)
        : rawBytes;
    return utf8.decode(bytes);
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
      final jsonStr = await _loadAssetString('assets/l10n/$cleanCode.json');
      loadedMap = kReleaseMode
          ? await compute(_parseJsonString, jsonStr)
          : _parseJsonString(jsonStr);
    } catch (_) {
      if (baseCode != cleanCode) {
        try {
          final jsonStr = await _loadAssetString('assets/l10n/$baseCode.json');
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