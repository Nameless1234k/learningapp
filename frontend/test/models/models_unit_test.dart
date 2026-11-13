import 'package:flutter_test/flutter_test.dart';
import 'package:learningapp/models/home_dashboard_model.dart';
import 'package:learningapp/models/lesson_model.dart';
import 'package:learningapp/models/subject_model.dart';
import 'package:learningapp/models/user_profile_model.dart';

void main() {
  group('Models Unit Tests (JSON Deserialization)', () {
    test('TC-MOD-01: HomeDashboardModel & TodaySessionModel parse an toàn', () {
      final json = {
        'greeting': 'Xin chào, Huy!',
        'userFullName': 'Lê Anh Huy',
        'userInitials': 'LH',
        'isNewUser': false,
        'todaySession': {
          'lessonId': 'l1',
          'subjectId': 's1',
          'subjectName': 'Triết học',
          'lessonNo': 2,
          'lessonTitle': 'Bài 2',
          'progressPercent': 45.5,
          'lastPosition': 5,
          'totalPages': 20,
          'pdfUrl': '/api/documents/files/Triethoc/bai2.pdf',
          'buttonText': 'Tiếp tục học',
          'status': 'IN_PROGRESS',
          'readingSeconds': 150,
        },
        'recentLessons': [
          {
            'lessonId': 'l1',
            'lessonTitle': 'Bài 2',
            'subjectName': 'Triết học',
            'progressPercent': 45.5,
            'lastPosition': 5,
            'pdfUrl': '/api/documents/files/Triethoc/bai2.pdf',
            'lastReadAt': '10:30 08/11/2026',
          }
        ]
      };

      final model = HomeDashboardModel.fromJson(json);

      expect(model.greeting, 'Xin chào, Huy!');
      expect(model.userFullName, 'Lê Anh Huy');
      expect(model.userInitials, 'LH');
      expect(model.isNewUser, isFalse);
      expect(model.todaySession?.lessonNo, 2);
      expect(model.todaySession?.progressPercent, 45.5);
      expect(model.todaySession?.buttonText, 'Tiếp tục học');
      expect(model.recentLessons.length, 1);
      expect(model.recentLessons[0].lastReadAt, '10:30 08/11/2026');
    });

    test('TC-MOD-02: SubjectListModel & SubjectItem parse chuẩn xác', () {
      final json = {
        'totalSubjects': 5,
        'readSubjects': 3,
        'subjects': [
          {
            'id': 'sub-uuid-1',
            'code': 'TRIET_HOC',
            'name': 'Triết học Mác - Lênin',
            'progressPercent': 60.0,
            'nextLesson': 'Bài tiếp theo: Bài 4',
            'totalLessons': 10,
            'completedLessons': 6,
          }
        ]
      };

      final model = SubjectListModel.fromJson(json);

      expect(model.totalSubjects, 5);
      expect(model.readSubjects, 3);
      expect(model.subjects.length, 1);
      expect(model.subjects[0].name, 'Triết học Mác - Lênin');
      expect(model.subjects[0].progressPercent, 60.0);
      expect(model.subjects[0].completedLessons, 6);
    });

    test('TC-MOD-03: SubjectDetailModel & LessonItem parse chuẩn', () {
      final json = {
        'subjectId': 'sub-uuid-1',
        'subjectName': 'Kinh tế chính trị',
        'totalLessons': 8,
        'progressPercent': 25.0,
        'lessons': [
          {
            'id': 'less-1',
            'lessonNo': 1,
            'title': 'Bài 1: Đối tượng KTCT',
            'estimatedMinutes': 20,
            'status': 'COMPLETED',
            'isRead': true,
            'pdfUrl': '/api/documents/files/KTCT/b1.pdf',
            'readingMinutes': 2,
            'readingSeconds': 120,
            'lastPosition': 10,
          }
        ]
      };

      final model = SubjectDetailModel.fromJson(json);

      expect(model.subjectId, 'sub-uuid-1');
      expect(model.subjectName, 'Kinh tế chính trị');
      expect(model.totalLessons, 8);
      expect(model.progressPercent, 25.0);
      expect(model.lessons.length, 1);
      expect(model.lessons[0].isRead, isTrue);
      expect(model.lessons[0].readingSeconds, 120);
      expect(model.lessons[0].lastPosition, 10);
    });

    test('TC-MOD-04: UserProfileModel & UserStatisticsModel parse an toàn', () {
      final profileJson = {
        'id': 'user-123',
        'firstName': 'Huy',
        'lastName': 'Lê Anh',
        'fullName': 'Lê Anh Huy',
        'email': 'huy@gmail.com',
        'phone': '0912345678',
        'role': 'USER',
      };

      final profile = UserProfileModel.fromJson(profileJson);
      expect(profile.fullName, 'Lê Anh Huy');
      expect(profile.phone, '0912345678');
      expect(profile.role, 'USER');

      final statsJson = {
        'hasData': false,
        'totalQuestions': 0,
        'message': 'Chưa có thống kê',
        'description': 'Bạn chưa hoàn thành câu hỏi trắc nghiệm nào.',
        'subjectScores': [],
      };

      final stats = UserStatisticsModel.fromJson(statsJson);
      expect(stats.hasData, isFalse);
      expect(stats.totalQuestions, 0);
      expect(stats.message, 'Chưa có thống kê');
    });
  });
}
