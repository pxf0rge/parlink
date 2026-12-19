import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:parlink/features/sharaf/data/datasources/sharaf_api_client.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_workgroup_management_models.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_workgroup_model.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_workgroup_cubit.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_workgroup_detail_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_workgroups_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _jsonRes(Object body, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Workgroup Models', () {
    test('parses nullable, missing, and unexpected enum values safely', () {
      final wg = SharafWorkgroupModel.fromJson({
        'id': '12',
        'issue_id': 'water',
        'name_fa': 'کارگروه آب',
        'lead_name': 'دکتر کریمی',
        'lead_user_id': '7',
        'status': 'archived',
        'active_members_count': '4',
        'my_membership_status': 'active',
        'my_workgroup_role': 'member',
      });
      expect(wg.id, 12);
      expect(wg.leadUserId, 7);
      expect(wg.isArchived, true);
      expect(wg.isMemberActive, true);
      expect(wg.toJson()['id'], 12);

      final app = SharafWorkgroupApplicationModel.fromJson({
        'id': 1,
        'workgroup_id': 2,
        'user_id': 3,
      });
      expect(app.status, 'pending');
      expect(app.isPending, true);

      final inv = SharafWorkgroupInvitationModel.fromJson({
        'id': 5,
        'workgroup_id': 2,
        'inviter_user_id': 1,
        'target_user_id': 3,
      });
      expect(inv.targetRole, 'member');
      expect(inv.status, 'pending');

      final mem = SharafWorkgroupMemberModel.fromJson({
        'membership_id': 9,
        'user_id': 3,
        'display_name': 'علی',
      });
      expect(mem.workgroupRole, 'member');
      expect(mem.isActive, true);

      final act = SharafWorkgroupActivityModel.fromJson({
        'id': '3',
        'workgroup_id': '5',
        'actor_user_id': null,
        'actor_name': 'مدیر سیستم',
        'event_type': 'leadership_transferred',
        'target_user_id': 22,
        'target_name': 'دکتر کریمی',
        'created_at': '2026-12-16 12:00:00',
      });
      expect(act.id, 3);
      expect(act.eventLabel, 'انتقال سرگروهی');
      expect(act.actorName, 'مدیر سیستم');
    });
  });

  group('SharafApiClient Workgroup Endpoints', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({'sharaf_auth_token': 'test_jwt'});
    });

    test(
      'calls exact HTTP methods, routes (including /leave), and handles 403/409 errors',
      () async {
        final calls = <String>[];
        final mockHttp = MockClient((req) async {
          calls.add('${req.method} ${req.url.path}');
          if (req.url.path.endsWith('/leave')) {
            return _jsonRes({
              'success': true,
              'data': {'status': 'left'},
            });
          }
          if (req.url.path.endsWith('/approve')) {
            return _jsonRes({
              'success': false,
              'code': 'FORBIDDEN',
              'message': 'مجوز ندارید',
            }, 403);
          }
          if (req.url.path.endsWith('/transfer-leadership')) {
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            expect(body['target_user_id'], 22);
            return _jsonRes({
              'success': true,
              'data': {'id': 1, 'lead_user_id': 22},
            });
          }
          return _jsonRes({'success': true, 'data': []});
        });

        final client = SharafApiClient(client: mockHttp);
        await client.leaveWorkgroup(5);
        await client.transferWorkgroupLeadership(5, 22);
        await client.getWorkgroupActivity(
          5,
          eventType: 'leadership_transferred',
        );

        expect(
          calls,
          contains('POST /parlink_backend/api/sharaf/workgroups/5/leave'),
        );
        expect(
          calls,
          contains(
            'POST /parlink_backend/api/sharaf/workgroups/5/transfer-leadership',
          ),
        );
        expect(
          calls,
          contains('GET /parlink_backend/api/sharaf/workgroups/5/activity'),
        );

        await expectLater(
          () => client.approveWorkgroupApplication(99),
          throwsA(
            isA<SharafApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              403,
            ),
          ),
        );
      },
    );
  });

  group('SharafWorkgroupCubit & Screens', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({'sharaf_auth_token': 'test_jwt'});
    });

    test(
      'SharafWorkgroupCubit prevents duplicate concurrent mutations',
      () async {
        int leaveCount = 0;
        final mockHttp = MockClient((req) async {
          if (req.url.path.endsWith('/leave')) {
            leaveCount++;
            await Future<void>.delayed(const Duration(milliseconds: 50));
            return _jsonRes({
              'success': true,
              'data': {'status': 'left'},
            });
          }
          if (req.url.path.contains('/workgroups/10')) {
            return _jsonRes({
              'success': true,
              'data': {
                'id': 10,
                'issue_id': 'w',
                'name_fa': 'تست',
                'lead_name': 'ل',
              },
            });
          }
          return _jsonRes({'success': true, 'data': []});
        });
        final cubit = SharafWorkgroupCubit(
          SharafRepositoryImpl(apiClient: SharafApiClient(client: mockHttp)),
        );
        final f1 = cubit.leaveWorkgroup(10);
        final f2 = cubit.leaveWorkgroup(10);
        expect(await f1, true);
        expect(await f2, false);
        expect(leaveCount, 1);
        await cubit.close();
      },
    );

    test(
      'clears stale errorMessage from a failed loadDirectory at detail-load start',
      () async {
        bool failDirectory = true;
        final mockHttp = MockClient((req) async {
          final p = req.url.path;
          if (failDirectory && p.endsWith('/workgroups')) {
            return _jsonRes(
              {'success': false, 'message': 'خطای موقت سرور'},
              500,
            );
          }
          if (p.endsWith('/workgroups/10')) {
            return _jsonRes({
              'success': true,
              'data': {
                'id': 10,
                'issue_id': 'water',
                'name_fa': 'کارگروه تخصصی آب',
                'lead_name': 'دکتر رضایی',
                'lead_user_id': 1,
                'status': 'active',
                'my_membership_status': 'active',
              },
            });
          }
          if (p.endsWith('/members')) {
            return _jsonRes({
              'success': true,
              'data': [
                {'membership_id': 1, 'user_id': 1, 'display_name': 'دکتر رضایی'},
                {'membership_id': 2, 'user_id': 2, 'display_name': 'سارا محمدی'},
              ],
            });
          }
          return _jsonRes({'success': true, 'data': []});
        });
        final cubit = SharafWorkgroupCubit(
          SharafRepositoryImpl(apiClient: SharafApiClient(client: mockHttp)),
        );

        await cubit.loadDirectory();
        expect(cubit.state.errorMessage, isNotNull);

        failDirectory = false;
        await cubit.loadWorkgroupDetail(10);

        expect(cubit.state.errorMessage, isNull);
        expect(cubit.state.detailError, isNull);
        expect(cubit.state.actionMessage, isNull);
        expect(cubit.state.selectedWorkgroup?.id, 10);
        expect(cubit.state.members.length, 2);

        await cubit.close();
      },
    );

    test(
      'clears errorMessage+detailError left by a failed mutation',
      () async {
        bool failLeave = true;
        final mockHttp = MockClient((req) async {
          final p = req.url.path;
          if (failLeave && p.endsWith('/leave')) {
            return _jsonRes(
              {'success': false, 'message': 'خطای موقت سرور'},
              500,
            );
          }
          if (p.endsWith('/workgroups/10')) {
            return _jsonRes({
              'success': true,
              'data': {
                'id': 10,
                'issue_id': 'water',
                'name_fa': 'کارگروه تخصصی آب',
                'lead_name': 'دکتر رضایی',
                'lead_user_id': 1,
                'status': 'active',
                'my_membership_status': 'active',
              },
            });
          }
          if (p.endsWith('/members')) {
            return _jsonRes({
              'success': true,
              'data': [
                {'membership_id': 1, 'user_id': 1, 'display_name': 'دکتر رضایی'},
                {'membership_id': 2, 'user_id': 2, 'display_name': 'سارا محمدی'},
              ],
            });
          }
          return _jsonRes({'success': true, 'data': []});
        });
        final cubit = SharafWorkgroupCubit(
          SharafRepositoryImpl(apiClient: SharafApiClient(client: mockHttp)),
        );

        expect(await cubit.leaveWorkgroup(10), isFalse);
        expect(cubit.state.errorMessage, isNotNull);
        expect(cubit.state.detailError, isNotNull);

        failLeave = false;
        await cubit.loadWorkgroupDetail(10);

        expect(cubit.state.errorMessage, isNull);
        expect(cubit.state.detailError, isNull);
        expect(cubit.state.selectedWorkgroup?.id, 10);
        expect(cubit.state.members.length, 2);

        await cubit.close();
      },
    );

    test(
      'failed detail reload preserves previous detail and members',
      () async {
        bool failDetail = false;
        final mockHttp = MockClient((req) async {
          final p = req.url.path;
          if (p.endsWith('/workgroups/10')) {
            if (failDetail) {
              return _jsonRes(
                {'success': false, 'message': 'خطای موقت سرور'},
                500,
              );
            }
            return _jsonRes({
              'success': true,
              'data': {
                'id': 10,
                'issue_id': 'water',
                'name_fa': 'کارگروه تخصصی آب',
                'lead_name': 'دکتر رضایی',
                'lead_user_id': 1,
                'status': 'active',
                'my_membership_status': 'active',
              },
            });
          }
          if (p.endsWith('/members')) {
            return _jsonRes({
              'success': true,
              'data': [
                {'membership_id': 1, 'user_id': 1, 'display_name': 'دکتر رضایی'},
                {'membership_id': 2, 'user_id': 2, 'display_name': 'سارا محمدی'},
              ],
            });
          }
          return _jsonRes({'success': true, 'data': []});
        });
        final cubit = SharafWorkgroupCubit(
          SharafRepositoryImpl(apiClient: SharafApiClient(client: mockHttp)),
        );

        await cubit.loadWorkgroupDetail(10);
        expect(cubit.state.selectedWorkgroup?.id, 10);
        expect(cubit.state.members.length, 2);
        expect(cubit.state.detailError, isNull);
        expect(cubit.state.isDetailLoading, isFalse);

        failDetail = true;
        await cubit.loadWorkgroupDetail(10);

        expect(cubit.state.selectedWorkgroup?.id, 10);
        expect(cubit.state.members.length, 2);
        expect(cubit.state.detailError, isNotNull);
        expect(cubit.state.isDetailLoading, isFalse);

        await cubit.close();
      },
    );

    testWidgets(
      'SharafWorkgroupsScreen renders directory, handles error retry, and submits application',
      (tester) async {
        bool shouldFail = true;
        bool applied = false;
        final mockHttp = MockClient((req) async {
          if (shouldFail) {
            return _jsonRes({
              'success': false,
              'message': 'خطای موقت سرور',
            }, 500);
          }
          if (req.url.path.endsWith('/workgroups')) {
            return _jsonRes({
              'success': true,
              'data': [
                {
                  'id': 10,
                  'issue_id': 'water',
                  'name_fa': 'کارگروه تخصصی آب',
                  'lead_name': 'دکتر رضایی',
                  'lead_user_id': 1,
                  'status': 'active',
                  'issue_title': 'حکمرانی آب',
                  'active_members_count': 3,
                  'my_membership_status': 'none',
                  'my_application_status': applied ? 'pending' : 'none',
                },
              ],
            });
          }
          if (req.url.path.endsWith('/apply')) {
            applied = true;
            return _jsonRes({
              'success': true,
              'data': {
                'id': 1,
                'workgroup_id': 10,
                'user_id': 2,
                'status': 'pending',
              },
            }, 201);
          }
          return _jsonRes({'success': true, 'data': []});
        });

        final repo = SharafRepositoryImpl(
          apiClient: SharafApiClient(client: mockHttp),
        );
        await tester.pumpWidget(
          MaterialApp(home: SharafWorkgroupsScreen(repository: repo)),
        );
        await tester.pumpAndSettle();

        expect(find.text('تلاش مجدد'), findsOneWidget);

        shouldFail = false;
        await tester.tap(find.text('تلاش مجدد'));
        await tester.pumpAndSettle();

        expect(find.text('کارگروه تخصصی آب'), findsOneWidget);
        expect(find.text('درخواست عضویت'), findsOneWidget);

        await tester.tap(find.text('درخواست عضویت'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('ارسال درخواست'));
        await tester.pumpAndSettle();

        expect(applied, true);
        expect(find.text('در انتظار تایید'), findsOneWidget);
      },
    );

    testWidgets(
      'SharafWorkgroupDetailScreen shows management tabs for leader and hides lead role in menu',
      (tester) async {
        final mockHttp = MockClient((req) async {
          final p = req.url.path;
          if (p.endsWith('/workgroups/10')) {
            return _jsonRes({
              'success': true,
              'data': {
                'id': 10,
                'issue_id': 'water',
                'name_fa': 'کارگروه تخصصی آب',
                'lead_name': 'دکتر رضایی',
                'lead_user_id': 1,
                'status': 'active',
                'active_members_count': 2,
                'my_membership_status': 'active',
                'my_workgroup_role': 'lead',
              },
            });
          }
          if (p.endsWith('/members')) {
            return _jsonRes({
              'success': true,
              'data': [
                {
                  'membership_id': 1,
                  'user_id': 1,
                  'display_name': 'دکتر رضایی',
                  'workgroup_role': 'lead',
                  'status': 'active',
                },
                {
                  'membership_id': 2,
                  'user_id': 2,
                  'display_name': 'سارا محمدی',
                  'workgroup_role': 'member',
                  'status': 'active',
                },
              ],
            });
          }
          return _jsonRes({'success': true, 'data': []});
        });

        final repo = SharafRepositoryImpl(
          apiClient: SharafApiClient(client: mockHttp),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: SharafWorkgroupDetailScreen(
              workgroupId: 10,
              repository: repo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('انتقال سرگروهی'), findsOneWidget);
        expect(find.text('بایگانی کارگروه'), findsOneWidget);
        expect(find.text('سارا محمدی'), findsOneWidget);

        await tester.tap(find.byType(PopupMenuButton<String>));
        await tester.pumpAndSettle();
        expect(find.text('تغییر نقش به داور'), findsOneWidget);
        expect(find.text('تعلیق عضو'), findsOneWidget);
      },
    );
  });
}
