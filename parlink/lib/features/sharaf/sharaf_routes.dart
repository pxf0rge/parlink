import 'package:flutter/material.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_ai_studio_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_field_board_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_gate_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_home_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_parliament_bridge_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_presskit_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_profile_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_role_picker_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_school_mission_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_student_task_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_workgroups_screen.dart';

abstract final class SharafRoutes {
  static const String entry = '/sharaf';
  static const String roles = '/sharaf/roles';
  static const String home = '/sharaf/home';
  static const String aiStudio = '/sharaf/ai-studio';
  static const String parliament = '/sharaf/parliament';
  static const String fieldBoard = '/sharaf/field-board';
  static const String presskit = '/sharaf/presskit';
  static const String schoolMission = '/sharaf/school-mission';
  static const String studentTask = '/sharaf/student-task';
  static const String profile = '/sharaf/profile';
  static const String workgroups = '/sharaf/workgroups';

  static Map<String, WidgetBuilder> get routes => {
        entry: (_) => const SharafGateScreen(),
        roles: (_) => const SharafRolePickerScreen(),
        home: (_) => const SharafHomeScreen(),
        aiStudio: (_) => const SharafAiStudioScreen(),
        parliament: (_) => const SharafParliamentBridgeScreen(),
        fieldBoard: (_) => const SharafFieldBoardScreen(),
        presskit: (_) => const SharafPresskitScreen(),
        schoolMission: (_) => const SharafSchoolMissionScreen(),
        studentTask: (_) => const SharafStudentTaskScreen(),
        profile: (_) => const SharafProfileScreen(),
        workgroups: (_) => const SharafWorkgroupsScreen(),
      };
}
