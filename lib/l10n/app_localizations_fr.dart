// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Clinique Chat';

  @override
  String get dashboard => 'Tableau de bord';

  @override
  String get messages => 'Messages';

  @override
  String get schedule => 'Planning';

  @override
  String get profile => 'Profil';

  @override
  String get settings => 'Paramètres';

  @override
  String get staff => 'Personnel';

  @override
  String get admin => 'Administration';

  @override
  String get tasks => 'Tâches';

  @override
  String get signOut => 'Déconnexion';

  @override
  String get signOutConfirm => 'Êtes-vous sûr de vouloir vous déconnecter ?';

  @override
  String get cancel => 'Annuler';

  @override
  String get save => 'Enregistrer';

  @override
  String get delete => 'Supprimer';

  @override
  String get create => 'Créer';

  @override
  String get edit => 'Modifier';

  @override
  String get search => 'Rechercher';

  @override
  String get today => 'Aujourd\'hui';

  @override
  String get yesterday => 'Hier';

  @override
  String get darkMode => 'Mode sombre';

  @override
  String get lightMode => 'Mode clair';

  @override
  String get systemMode => 'Mode système';

  @override
  String get language => 'Langue';

  @override
  String get english => 'Anglais';

  @override
  String get arabic => 'Arabe';

  @override
  String get french => 'Français';

  @override
  String get signIn => 'Connexion';

  @override
  String get signUp => 'Inscription';

  @override
  String get email => 'Email';

  @override
  String get password => 'Mot de passe';

  @override
  String get fullName => 'Nom complet';

  @override
  String get location => 'Emplacement';

  @override
  String get noAppointments => 'Aucun rendez-vous aujourd\'hui';

  @override
  String get noNotifications => 'Aucune notification';

  @override
  String get noTasks => 'Aucune tâche urgente';

  @override
  String get noUsers => 'Aucun utilisateur trouvé';

  @override
  String get markAllRead => 'Tout marquer lu';

  @override
  String get todaysSchedule => 'Rendez-vous du jour';

  @override
  String get urgentTasks => 'Tâches urgentes';

  @override
  String get notifications => 'Notifications';

  @override
  String get appointmentActions => 'Actions du rendez-vous';

  @override
  String get cancelAppointment => 'Annuler le rendez-vous';

  @override
  String get reschedule => 'Reprogrammer';

  @override
  String get reopenAppointment => 'Rouvrir le rendez-vous';

  @override
  String get newUrgentTask => 'Nouvelle tâche urgente';

  @override
  String get taskTitle => 'Titre de la tâche';

  @override
  String get add => 'Ajouter';

  @override
  String get selectDoctor => 'Sélectionner un médecin';

  @override
  String get doctor => 'Médecin';

  @override
  String get newMessage => 'Nouveau message';

  @override
  String get typeMessage => 'Écrivez un message...';

  @override
  String get send => 'Envoyer';

  @override
  String get online => 'En ligne';

  @override
  String get offline => 'Hors ligne';

  @override
  String get typing => 'écrit...';

  @override
  String get recording => 'Enregistrement';

  @override
  String get replyTo => 'Répondre à';

  @override
  String get encryptionKeys => 'Clés de chiffrement';

  @override
  String get publicKey => 'Clé publique';

  @override
  String get rotateKeys => 'Rotation des clés';

  @override
  String get copy => 'Copier';

  @override
  String get rotate => 'Rotation';

  @override
  String get appInfo => 'Info application';

  @override
  String get version => 'Version';

  @override
  String get clearImageCache => 'Vider le cache d\'images';

  @override
  String get freeUpSpace => 'Libérer de l\'espace';

  @override
  String get profileUpdated => 'Profil mis à jour';

  @override
  String get encryptionKeysRotated => 'Clés de chiffrement renouvelées';

  @override
  String get publicKeyCopied => 'Clé publique copiée';

  @override
  String get imageCacheCleared => 'Cache d\'images vidé';

  @override
  String roleUpdated(String role) {
    return 'Rôle mis à jour vers $role';
  }

  @override
  String get totalUsers => 'Utilisateurs';

  @override
  String get totalMessages => 'Messages';

  @override
  String get appointmentsToday => 'Aujourd\'hui';

  @override
  String get appointmentsMonth => 'Mois';

  @override
  String get pendingTasks => 'En attente';

  @override
  String get analytics => 'Analytiques';

  @override
  String get userManagement => 'Utilisateurs';

  @override
  String get searchByName => 'Rechercher par nom...';

  @override
  String get all => 'Tous';

  @override
  String get confirm => 'Confirmé';

  @override
  String get scheduled => 'Planifié';

  @override
  String get completed => 'Terminé';

  @override
  String get cancelled => 'Annulé';

  @override
  String get saving => 'Enregistrement...';

  @override
  String get loading => 'Chargement...';

  @override
  String get errorGeneric => 'Une erreur est survenue';

  @override
  String get noInternet => 'Pas de connexion internet';

  @override
  String get retry => 'Réessayer';

  @override
  String get ok => 'OK';

  @override
  String get yes => 'Oui';

  @override
  String get no => 'Non';

  @override
  String get newGroup => 'Nouveau groupe';

  @override
  String get groupName => 'Nom du groupe';

  @override
  String get groupDescription => 'Description';

  @override
  String get members => 'Membres';

  @override
  String get tagline => 'Connectez-vous avec les meilleurs médecins';

  @override
  String get welcomeBack => 'Bon retour';

  @override
  String get createAccount => 'Créer un compte';

  @override
  String get nameRequired => 'Le nom est requis';

  @override
  String get emailRequired => 'L\'email est requis';

  @override
  String get validEmail => 'Entrez un email valide';

  @override
  String get passwordRequired => 'Le mot de passe est requis';

  @override
  String get passwordMinLength => 'Au moins 6 caractères';

  @override
  String get noAccount => 'Pas de compte ? Inscrivez-vous';

  @override
  String get haveAccount => 'Déjà un compte ? Connectez-vous';

  @override
  String get invalidCredentials =>
      'Email ou mot de passe incorrect. Veuillez réessayer.';

  @override
  String get emailExists => 'Un compte avec cet email existe déjà.';

  @override
  String get passwordWeak =>
      'Le mot de passe doit comporter au moins 6 caractères.';

  @override
  String get emailNotConfirmed =>
      'Veuillez confirmer votre email avant de vous connecter.';

  @override
  String get accountCreated =>
      'Compte créé ! Vérifiez votre email pour confirmer.';

  @override
  String get enterName => 'Veuillez entrer votre nom complet';

  @override
  String countToday(int count) {
    return '$count aujourd\'hui';
  }

  @override
  String get unknown => 'Inconnu';

  @override
  String get patient => 'Patient';

  @override
  String get reply => 'Répondre';

  @override
  String get forward => 'Transférer';

  @override
  String get noMessagesYet => 'Pas encore de messages';

  @override
  String get sendMessageToStart => 'Envoyez un message pour commencer';

  @override
  String get searchMessages => 'Rechercher des messages...';

  @override
  String get gallery => 'Galerie';

  @override
  String get file => 'Fichier';

  @override
  String get voice => 'Audio';

  @override
  String get stop => 'Arrêter';

  @override
  String resultsFound(int count) {
    return '$count résultats trouvés';
  }

  @override
  String get forwarded => 'Transféré';

  @override
  String get group => 'Groupe';

  @override
  String get failedToLoadImage => 'Échec du chargement de l\'image';

  @override
  String get typeToSearch => 'Tapez pour rechercher des messages';

  @override
  String get noResults => 'Aucun résultat trouvé';

  @override
  String get saveChanges => 'Enregistrer les modifications';

  @override
  String get notGenerated => 'Non généré';

  @override
  String get rotateKeysTitle => 'Rotation des clés de chiffrement';

  @override
  String get rotateKeysConfirm =>
      'Cela générera une nouvelle paire de clés. Les messages cryptés existants resteront cryptés avec votre ancienne clé et deviendront illisibles. Continuer ?';

  @override
  String get phone => 'Téléphone';

  @override
  String get specialty => 'Spécialité';

  @override
  String get specialtyHint => 'ex. Cardiologie, Pédiatrie';

  @override
  String get staffDirectory => 'Annuaire du personnel';

  @override
  String get searchByHint => 'Rechercher par nom, rôle, spécialité...';

  @override
  String noStaffMatching(String query) {
    return 'Aucun personnel correspondant à \"$query\"';
  }

  @override
  String get noStaffFound => 'Aucun personnel trouvé';

  @override
  String get adminPanel => 'Panneau d\'administration';

  @override
  String totalCount(int count) {
    return '$count total';
  }

  @override
  String get createGroupTitle => 'Créer un groupe';

  @override
  String get createGroupButton => 'Créer le groupe';

  @override
  String get addMembers => 'Ajouter des membres';

  @override
  String get descriptionOptional => 'Description (optionnelle)';

  @override
  String get groups => 'GROUPES';

  @override
  String get directMessages => 'MESSAGES DIRECTS';

  @override
  String get noConversations => 'Aucune conversation';

  @override
  String get selectConversation => 'Sélectionnez une conversation';

  @override
  String get choosePersonOrGroup =>
      'Choisissez une personne ou un groupe pour chatter';

  @override
  String get upcomingAppointment => 'Rendez-vous à venir';

  @override
  String get joinNow => 'Rejoindre';

  @override
  String get noAppointmentsForDate => 'Aucun rendez-vous';

  @override
  String get forwardTo => 'Transférer à...';

  @override
  String get messageForwarded => 'Message transféré';

  @override
  String get searchHint => 'Rechercher...';

  @override
  String get contacts => 'Contacts';
}
