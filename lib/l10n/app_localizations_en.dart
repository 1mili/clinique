// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Clinique Chat';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get messages => 'Messages';

  @override
  String get schedule => 'Schedule';

  @override
  String get profile => 'Profile';

  @override
  String get settings => 'Settings';

  @override
  String get staff => 'Staff';

  @override
  String get admin => 'Admin';

  @override
  String get tasks => 'Tasks';

  @override
  String get signOut => 'Sign Out';

  @override
  String get signOutConfirm => 'Are you sure you want to sign out?';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get create => 'Create';

  @override
  String get edit => 'Edit';

  @override
  String get search => 'Search';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get darkMode => 'Dark Mode';

  @override
  String get lightMode => 'Light Mode';

  @override
  String get systemMode => 'System Mode';

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get arabic => 'Arabic';

  @override
  String get french => 'French';

  @override
  String get signIn => 'Sign In';

  @override
  String get signUp => 'Sign Up';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get fullName => 'Full Name';

  @override
  String get location => 'Location';

  @override
  String get noAppointments => 'No appointments today';

  @override
  String get noNotifications => 'No notifications';

  @override
  String get noTasks => 'No urgent tasks';

  @override
  String get noUsers => 'No users found';

  @override
  String get markAllRead => 'Mark all read';

  @override
  String get todaysSchedule => 'Today\'s Schedule';

  @override
  String get urgentTasks => 'Urgent Tasks';

  @override
  String get notifications => 'Notifications';

  @override
  String get appointmentActions => 'Appointment Actions';

  @override
  String get cancelAppointment => 'Cancel Appointment';

  @override
  String get reschedule => 'Reschedule';

  @override
  String get reopenAppointment => 'Reopen Appointment';

  @override
  String get newUrgentTask => 'New Urgent Task';

  @override
  String get taskTitle => 'Task title';

  @override
  String get add => 'Add';

  @override
  String get selectDoctor => 'Select Doctor';

  @override
  String get doctor => 'Doctor';

  @override
  String get newMessage => 'New Message';

  @override
  String get typeMessage => 'Type a message...';

  @override
  String get send => 'Send';

  @override
  String get online => 'Online';

  @override
  String get offline => 'Offline';

  @override
  String get typing => 'typing...';

  @override
  String get recording => 'Recording';

  @override
  String get replyTo => 'Replying to';

  @override
  String get encryptionKeys => 'Encryption Keys';

  @override
  String get publicKey => 'Public Key';

  @override
  String get rotateKeys => 'Rotate Keys';

  @override
  String get copy => 'Copy';

  @override
  String get rotate => 'Rotate';

  @override
  String get appInfo => 'App Info';

  @override
  String get version => 'Version';

  @override
  String get clearImageCache => 'Clear Image Cache';

  @override
  String get freeUpSpace => 'Free up storage space';

  @override
  String get profileUpdated => 'Profile updated';

  @override
  String get encryptionKeysRotated => 'Encryption keys rotated';

  @override
  String get publicKeyCopied => 'Public key copied';

  @override
  String get imageCacheCleared => 'Image cache cleared';

  @override
  String roleUpdated(String role) {
    return 'Role updated to $role';
  }

  @override
  String get totalUsers => 'Users';

  @override
  String get totalMessages => 'Messages';

  @override
  String get appointmentsToday => 'Today';

  @override
  String get appointmentsMonth => 'Month';

  @override
  String get pendingTasks => 'Pending';

  @override
  String get analytics => 'Analytics';

  @override
  String get userManagement => 'Users';

  @override
  String get searchByName => 'Search by name...';

  @override
  String get all => 'All';

  @override
  String get confirm => 'Confirmed';

  @override
  String get scheduled => 'Scheduled';

  @override
  String get completed => 'Completed';

  @override
  String get cancelled => 'Cancelled';

  @override
  String get saving => 'Saving...';

  @override
  String get loading => 'Loading...';

  @override
  String get errorGeneric => 'Something went wrong';

  @override
  String get noInternet => 'No internet connection';

  @override
  String get retry => 'Retry';

  @override
  String get ok => 'OK';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get newGroup => 'New Group';

  @override
  String get groupName => 'Group Name';

  @override
  String get groupDescription => 'Description';

  @override
  String get members => 'Members';

  @override
  String get tagline => 'Connect with top doctors';

  @override
  String get welcomeBack => 'Welcome Back';

  @override
  String get createAccount => 'Create Account';

  @override
  String get nameRequired => 'Name is required';

  @override
  String get emailRequired => 'Email is required';

  @override
  String get validEmail => 'Enter a valid email';

  @override
  String get passwordRequired => 'Password is required';

  @override
  String get passwordMinLength => 'At least 6 characters';

  @override
  String get noAccount => 'Don\'t have an account? Sign Up';

  @override
  String get haveAccount => 'Already have an account? Sign In';

  @override
  String get invalidCredentials =>
      'Invalid email or password. Please try again.';

  @override
  String get emailExists => 'An account with this email already exists.';

  @override
  String get passwordWeak => 'Password must be at least 6 characters.';

  @override
  String get emailNotConfirmed =>
      'Please confirm your email before signing in.';

  @override
  String get accountCreated => 'Account created! Check your email to confirm.';

  @override
  String get enterName => 'Please enter your full name';

  @override
  String countToday(int count) {
    return '$count today';
  }

  @override
  String get unknown => 'Unknown';

  @override
  String get patient => 'Patient';

  @override
  String get reply => 'Reply';

  @override
  String get forward => 'Forward';

  @override
  String get noMessagesYet => 'No messages yet';

  @override
  String get sendMessageToStart => 'Send a message to start';

  @override
  String get searchMessages => 'Search messages...';

  @override
  String get gallery => 'Gallery';

  @override
  String get file => 'File';

  @override
  String get voice => 'Voice';

  @override
  String get stop => 'Stop';

  @override
  String resultsFound(int count) {
    return '$count results found';
  }

  @override
  String get forwarded => 'Forwarded';

  @override
  String get group => 'Group';

  @override
  String get failedToLoadImage => 'Failed to load image';

  @override
  String get typeToSearch => 'Type to search messages';

  @override
  String get noResults => 'No results found';

  @override
  String get saveChanges => 'Save Changes';

  @override
  String get notGenerated => 'Not generated';

  @override
  String get rotateKeysTitle => 'Rotate Encryption Keys';

  @override
  String get rotateKeysConfirm =>
      'This will generate a new key pair. Existing encrypted messages will remain encrypted with your old key and become unreadable. Continue?';

  @override
  String get phone => 'Phone';

  @override
  String get specialty => 'Specialty';

  @override
  String get specialtyHint => 'e.g. Cardiology, Pediatrics';

  @override
  String get staffDirectory => 'Staff Directory';

  @override
  String get searchByHint => 'Search by name, role, specialty...';

  @override
  String noStaffMatching(String query) {
    return 'No staff matching \"$query\"';
  }

  @override
  String get noStaffFound => 'No staff found';

  @override
  String get adminPanel => 'Admin Panel';

  @override
  String totalCount(int count) {
    return '$count total';
  }

  @override
  String get createGroupTitle => 'Create Group';

  @override
  String get createGroupButton => 'Create Group';

  @override
  String get addMembers => 'Add Members';

  @override
  String get descriptionOptional => 'Description (optional)';

  @override
  String get groups => 'GROUPS';

  @override
  String get directMessages => 'DIRECT MESSAGES';

  @override
  String get noConversations => 'No conversations yet';

  @override
  String get selectConversation => 'Select a conversation';

  @override
  String get choosePersonOrGroup =>
      'Choose a person or group to start chatting';

  @override
  String get upcomingAppointment => 'Upcoming Appointment';

  @override
  String get joinNow => 'Join Now';

  @override
  String get noAppointmentsForDate => 'No appointments';

  @override
  String get forwardTo => 'Forward to...';

  @override
  String get messageForwarded => 'Message forwarded';

  @override
  String get searchHint => 'Search...';

  @override
  String get contacts => 'Contacts';
}
