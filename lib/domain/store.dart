import 'core.dart';
import 'training_record.dart';

abstract class AppStore {
  Future<void> init({String? path});
  Future<DeviceSettings> readSettings();
  Future<void> saveSettings(DeviceSettings settings);
  Future<void> wipe();

  /// Deletes practice history for every child. Profiles and the account stay.
  Future<void> clearLearningRecords();
  Future<List<Learner>> readLearners();
  Future<void> saveLearner(Learner learner);
  Future<void> deleteLearner(String id);
  Future<void> putAttempt(Attempt attempt);
  Future<List<Attempt>> attempts(String learnerId);
  Future<void> putWrong(WrongItem item);
  Future<void> saveWrong(WrongItem item);
  Future<List<WrongItem>> wrongs(String learnerId, {DateTime? now});
  Future<void> deleteWrong(String learnerId, String id);
  Future<void> saveMastery(Mastery mastery);
  Future<Mastery?> mastery(String learnerId, String trickId);
  Future<List<Mastery>> masteries(String learnerId);
  Future<void> saveSpeed(SpeedRound round);
  Future<List<SpeedRound>> speeds(String learnerId);
  Future<void> saveAssignment(Assignment assignment);
  Future<Assignment?> openAssignment(String learnerId, String localDate);
  Future<void> saveSnapshot(SessionSnapshot snapshot);
  Future<SessionSnapshot?> snapshot(String learnerId);
  Future<void> clearSnapshot(String learnerId);
  Future<void> saveCertificate(Certificate certificate);
  Future<List<Certificate>> certificates(String learnerId);
  Future<void> saveTraining(TrainingPractice practice, DateTime now);
  Future<List<TrainingPractice>> readTraining(String learnerId, DateTime now);
  Future<String> readReportNote(String learnerId);
  Future<void> saveReportNote(String learnerId, String note);
  Future<void> saveFeedback(String text, {String contact = ''});
  Future<SpeedConfig?> readSpeedSetup(String learnerId);
  Future<void> saveSpeedSetup(String learnerId, SpeedConfig config);
  Future<PracticeLevel> readPracticeLevel(String learnerId, String track);
  Future<void> savePracticeLevel(
    String learnerId,
    String track,
    PracticeLevel level,
  );
  void setSession({required bool childMode, String? learnerId});
}
