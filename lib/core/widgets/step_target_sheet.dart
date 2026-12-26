import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/widgets/bloomi_overlays.dart';
import 'package:bloomi/core/widgets/pill_button.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class StepTargetSheet extends StatelessWidget {
  final int currentTarget;
  final Future<void> Function(int newTarget) onTargetSaved;

  const StepTargetSheet({
    super.key,
    required this.currentTarget,
    required this.onTargetSaved,
  });

  @override
  Widget build(BuildContext context) {
    return _NumericTargetSheet(
      currentTarget: currentTarget > 0 ? currentTarget : 10000,
      title: 'Daily Step Target',
      subtitle: 'Change your target anytime to match your routine',
      icon: CupertinoIcons.compass,
      accentColor: AppColors.mint,
      unitSuffix: 'steps/day',
      unitWord: 'steps',
      minTarget: 1000,
      maxTarget: 50000,
      stepDelta: 500,
      presets: const [5000, 8000, 10000, 12000, 15000],
      formatPreset: (n) => n >= 1000 ? '${n ~/ 1000}k steps' : '$n steps',
      savedToastMessage: (val) => 'Step target updated to $val steps! 🎯',
      onTargetSaved: onTargetSaved,
    );
  }
}

class _NumericTargetSheet extends StatefulWidget {
  const _NumericTargetSheet({
    required this.currentTarget,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.unitSuffix,
    required this.unitWord,
    required this.minTarget,
    required this.maxTarget,
    required this.stepDelta,
    required this.presets,
    required this.formatPreset,
    required this.savedToastMessage,
    required this.onTargetSaved,
  });

  final int currentTarget;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final String unitSuffix;
  final String unitWord;
  final int minTarget;
  final int maxTarget;
  final int stepDelta;
  final List<int> presets;
  final String Function(int value) formatPreset;
  final String Function(int value) savedToastMessage;
  final Future<void> Function(int newTarget) onTargetSaved;

  @override
  State<_NumericTargetSheet> createState() => _NumericTargetSheetState();
}

class _NumericTargetSheetState extends State<_NumericTargetSheet> {
  late final TextEditingController _controller;
  late int _selectedTarget;
  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _selectedTarget = widget.currentTarget.clamp(
      widget.minTarget,
      widget.maxTarget,
    );
    _controller = TextEditingController(text: _selectedTarget.toString());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPresetSelected(int target) {
    setState(() {
      _selectedTarget = target;
      _controller.text = target.toString();
      _errorText = null;
    });
  }

  void _adjust(int delta) {
    final current = int.tryParse(_controller.text) ?? _selectedTarget;
    final updated = (current + delta).clamp(widget.minTarget, widget.maxTarget);
    setState(() {
      _selectedTarget = updated;
      _controller.text = updated.toString();
      _errorText = null;
    });
  }

  Future<void> _save() async {
    final val = int.tryParse(_controller.text);
    if (val == null || val < widget.minTarget) {
      setState(
        () => _errorText =
            'Please enter a target of at least ${widget.minTarget} ${widget.unitWord}.',
      );
      return;
    }
    if (val > widget.maxTarget) {
      setState(
        () => _errorText =
            'Daily target cannot exceed ${widget.maxTarget} ${widget.unitWord}.',
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      await widget.onTargetSaved(val);
      if (mounted) {
        BloomiToast.show(context, message: widget.savedToastMessage(val));
        Navigator.of(context).pop(val);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorText = 'Failed to save target. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) => ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight),
            child: Container(
              decoration: BoxDecoration(
                color: context.appSurface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Handle bar
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: context.appSlate.withAlpha(60),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Header
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: widget.accentColor.withAlpha(120),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            widget.icon,
                            color: context.appInk,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.title,
                                style: TextStyle(
                                  fontFamily: 'Baloo 2',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 20,
                                  color: context.appInk,
                                ),
                              ),
                              Text(
                                widget.subtitle,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.appSlate,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            CupertinoIcons.clear,
                            color: context.appSlate,
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Stepper and input field
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: context.appBackground,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.cardRadius,
                        ),
                        border: Border.all(color: context.appBorderColor),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(CupertinoIcons.minus_circle),
                            color: context.appSlate,
                            onPressed: () => _adjust(-widget.stepDelta),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              keyboardType: TextInputType.number,
                              scrollPadding: const EdgeInsets.only(bottom: 24),
                              textAlign: TextAlign.center,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              style: TextStyle(
                                fontFamily: 'Baloo 2',
                                fontWeight: FontWeight.w800,
                                fontSize: 28,
                                color: context.appInk,
                              ),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                suffixText: widget.unitSuffix,
                                suffixStyle: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: context.appSlate,
                                ),
                              ),
                              onChanged: (text) {
                                final val = int.tryParse(text);
                                if (val != null) {
                                  setState(() {
                                    _selectedTarget = val;
                                    _errorText = null;
                                  });
                                }
                              },
                            ),
                          ),
                          IconButton(
                            icon: const Icon(CupertinoIcons.add_circled),
                            color: widget.accentColor,
                            onPressed: () => _adjust(widget.stepDelta),
                          ),
                        ],
                      ),
                    ),

                    if (_errorText != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _errorText!,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],

                    const SizedBox(height: AppSpacing.md),

                    // Quick preset chips
                    Text(
                      'Quick Presets',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: context.appInk,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: widget.presets.map((target) {
                        final isSelected = target == _selectedTarget;
                        return ChoiceChip(
                          label: Text(widget.formatPreset(target)),
                          selected: isSelected,
                          selectedColor: widget.accentColor,
                          backgroundColor: context.appBackground,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? Theme.of(context).colorScheme.onPrimary
                                : context.appInk,
                          ),
                          onSelected: (_) => _onPresetSelected(target),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: AppSpacing.lg),

                    // Save button
                    SizedBox(
                      width: double.infinity,
                      child: PillButton(
                        label: 'Save Target',
                        isLoading: _isSaving,
                        icon: CupertinoIcons.checkmark_circle_fill,
                        variant: PillButtonVariant.primary,
                        onPressed: _save,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<int?> showStepTargetModal(
  BuildContext context, {
  required int currentTarget,
  required Future<void> Function(int newTarget) onTargetSaved,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StepTargetSheet(
      currentTarget: currentTarget,
      onTargetSaved: onTargetSaved,
    ),
  );
}

Future<int?> showWaterTargetModal(
  BuildContext context, {
  required int currentTargetMl,
  required Future<void> Function(int newTargetMl) onTargetSaved,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _NumericTargetSheet(
      currentTarget: currentTargetMl > 0 ? currentTargetMl : 2500,
      title: 'Daily Water Target',
      subtitle: 'Adjust your daily hydration goal anytime',
      icon: CupertinoIcons.drop_fill,
      accentColor: AppColors.sky,
      unitSuffix: 'ml/day',
      unitWord: 'ml',
      minTarget: 500,
      maxTarget: 8000,
      stepDelta: 250,
      presets: const [1500, 2000, 2500, 3000, 3500, 4000],
      formatPreset: (n) => n % 1000 == 0
          ? '${n ~/ 1000}L (${n}ml)'
          : '${(n / 1000.0).toStringAsFixed(1)}L',
      savedToastMessage: (val) => 'Water target updated to $val ml! 💧',
      onTargetSaved: onTargetSaved,
    ),
  );
}
