import 'package:flutter/material.dart';

/// Complete bilingual (English + Tamil) string catalog for Arangam.
class ArangamStrings {
  final String langCode;

  const ArangamStrings(this.langCode);

  static ArangamStrings of(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    return ArangamStrings(code == 'ta' ? 'ta' : 'en');
  }

  bool get isTamil => langCode == 'ta';

  String get appTitle => isTamil ? 'அரங்கம்' : 'Arangam';
  String get appSubtitle =>
      isTamil ? 'நவீன காணொளி சபை மேடை' : 'A Modern Stage for Live Gatherings';
  String get displayName => isTamil ? 'உங்கள் பெயர்' : 'Your Display Name';
  String get displayNameHint =>
      isTamil ? 'எ.கா., செழியன்' : 'e.g., Ananya';
  String get createMeeting =>
      isTamil ? 'புதிய அரங்கம் தொடங்கு' : 'Start a New Stage';
  String get joinMeeting =>
      isTamil ? 'அரங்கில் இணை' : 'Join a Stage';
  String get meetingCodeOrLink =>
      isTamil ? 'குறியீடு அல்லது இணைப்பு' : 'Meeting Code or Link';
  String get meetingCodeHint =>
      isTamil ? 'abc-defg-hij அல்லது /room/...' : 'abc-defg-hij or full link';
  String get chooseRoomType =>
      isTamil ? 'அரங்க வகை' : 'Choose Stage Type';

  // Room types
  String get classroomTitle => isTamil ? 'வகுப்பறை' : 'Classroom';
  String get classroomDesc => isTamil
      ? 'ஆசிரியர் மேடையில்; மாணவர்கள் கை உயர்த்திப் பேசலாம்.'
      : 'Host leads on stage; students raise hand to speak.';

  String get discussionTitle => isTamil ? 'கலந்துரையாடல்' : 'Discussion Circle';
  String get discussionDesc => isTamil
      ? 'அனைவரும் சமமாகப் பேசவும் தோன்றவும் கூடிய வட்டம்.'
      : 'Open circle where everyone can speak and share freely.';

  String get presentationTitle =>
      isTamil ? 'மேடை உரை' : 'Presentation Stage';
  String get presentationDesc => isTamil
      ? 'பேச்சாளர்கள் மேடையில்; பார்வையாளர்கள் எதிர்வினை & கை உயர்த்தல்.'
      : 'Featured speakers on stage; audience listens and reacts.';

  String get casualTitle => isTamil ? 'சாதாரண சந்திப்பு' : 'Casual Hangout';
  String get casualDesc => isTamil
      ? 'அனைவரும் உடனே மேடையில் இணையும் நட்பு அரங்கம்.'
      : 'Relaxed gathering with everyone on stage together.';

  // Settings
  String get serverSettings =>
      isTamil ? 'சேவையக அமைப்புகள்' : 'Server Settings';
  String get tokenServerUrl =>
      isTamil ? 'டோக்கன் சேவையக URL' : 'Token Server URL';
  String get save => isTamil ? 'சேமி' : 'Save';
  String get cancel => isTamil ? 'ரத்து செய்' : 'Cancel';
  String get darkTheme => isTamil ? 'இருண்ட தோற்றம்' : 'Dark Theme';
  String get lightTheme => isTamil ? 'ஒளி தோற்றம்' : 'Light Theme';

  // Validation & Errors
  String get enterNameError =>
      isTamil ? 'தயவுசெய்து உங்கள் பெயரை உள்ளிடவும்.' : 'Please enter your display name.';
  String get invalidCodeError => isTamil
      ? 'சரியான குறியீட்டை உள்ளிடவும் (abc-defg-hij).'
      : 'Enter a valid meeting code (e.g. abc-defg-hij) or room link.';
  String get permissionDenied => isTamil
      ? 'கேமரா அல்லது மைக் அனுமதி மறுக்கப்பட்டது. அமைப்புகளில் அனுமதிக்கவும்.'
      : 'Camera or microphone permission was denied. Check browser or device settings.';
  String get connectionFailed => isTamil
      ? 'அரங்குடன் இணைக்க முடியவில்லை. இணையம் மற்றும் டோக்கன் சேவையகத்தைச் சரிபார்க்கவும்.'
      : 'Could not connect to the stage. Check your network and token server URL.';

  // Lobby
  String get lobbyTitle => isTamil ? 'மேடைக்கு முன் சரிபார்ப்பு' : 'Green Room';
  String get enterStage => isTamil ? 'அரங்கில் நுழை' : 'Enter the Stage';
  String get camera => isTamil ? 'கேமரா' : 'Camera';
  String get microphone => isTamil ? 'மைக்ரோஃபோன்' : 'Microphone';
  String get speaker => isTamil ? 'ஒலிபெருக்கி' : 'Speaker';
  String get cameraOff => isTamil ? 'கேமரா நிறுத்தப்பட்டது' : 'Camera is off';
  String get lowBandwidthMode =>
      isTamil ? 'குறைந்த இணையப் பயன்பாடு' : 'Low-Bandwidth Mode';
  String get lowBandwidthHint => isTamil
      ? 'ஒலி முன்னுரிமை • குறைந்த காணொளி தரம்'
      : 'Audio-first • Reduced video quality';
  String get copyLink => isTamil ? 'இணைப்பை நகலெடு' : 'Copy Link';
  String get linkCopied =>
      isTamil ? 'அரங்க இணைப்பு நகலெடுக்கப்பட்டது!' : 'Stage link copied!';
  String get audienceJoinNotice => isTamil
      ? 'நீங்கள் பார்வையாளராக இணைவீர்கள். பேச கை உயர்த்தலாம்.'
      : 'You will join in the audience. Raise your hand anytime to request the stage.';

  // Meeting UI
  String get onStageLabel => isTamil ? 'மேடை' : 'On Stage';
  String get audienceLabel => isTamil ? 'பார்வையாளர்கள்' : 'Audience';
  String get hostBadge => isTamil ? 'நடத்துநர்' : 'Host';
  String get youLabel => isTamil ? 'நீங்கள்' : 'You';
  String get spotlightBadge => isTamil ? 'சிறப்பு கவனம்' : 'Spotlight';
  String get mute => isTamil ? 'ஒலி நிறுத்து' : 'Mute';
  String get unmute => isTamil ? 'ஒலி இயக்கு' : 'Unmute';
  String get stopVideo => isTamil ? 'கேமரா நிறுத்து' : 'Camera Off';
  String get startVideo => isTamil ? 'கேமரா இயக்கு' : 'Camera On';
  String get switchCamera => isTamil ? 'கேமரா மாற்று' : 'Switch Camera';
  String get shareScreen => isTamil ? 'திரை பகிர்' : 'Share Screen';
  String get stopShare => isTamil ? 'பகிர்வை நிறுத்து' : 'Stop Sharing';
  String get raiseHand => isTamil ? 'கை உயர்த்து' : 'Raise Hand';
  String get lowerHand => isTamil ? 'கையைத் தாழ்த்து' : 'Lower Hand';
  String get chat => isTamil ? 'உரையாடல்' : 'Chat';
  String get participants => isTamil ? 'பங்கேற்பாளர்கள்' : 'People';
  String get reactions => isTamil ? 'எதிர்வினைகள்' : 'React';
  String get leave => isTamil ? 'வெளியேறு' : 'Leave';
  String get reconnecting =>
      isTamil ? 'மீண்டும் இணைக்கப்படுகிறது...' : 'Reconnecting to the stage...';
  String get tapToEnableAudio =>
      isTamil ? 'ஒலியைக் கேட்க இங்கே தட்டவும்' : 'Tap to enable meeting audio';
  String get waitingForSpeakers => isTamil
      ? 'மேடையில் பேச்சாளர்களுக்காகக் காத்திருக்கிறது...'
      : 'Waiting for speakers to take the stage...';

  // Chat & Host Controls
  String get chatPlaceholder =>
      isTamil ? 'செய்தி எழுதுங்கள்...' : 'Send a message to the hall...';
  String get noMessagesYet => isTamil
      ? 'இன்னும் செய்திகள் இல்லை. உரையாடலைத் தொடங்குங்கள்!'
      : 'No messages yet. Say hello to the hall!';
  String get stageRequests => isTamil ? 'மேடை கோரிக்கைகள்' : 'Stage Requests';
  String get approveToStage =>
      isTamil ? 'மேடைக்கு அழை' : 'Bring to Stage';
  String get removeFromStage =>
      isTamil ? 'மேடையிலிருந்து நீக்கு' : 'Move to Audience';
  String get muteParticipant =>
      isTamil ? 'ஒலி நிறுத்து' : 'Mute Mic';
  String get removeParticipant =>
      isTamil ? 'அரங்கிலிருந்து நீக்கு' : 'Remove';
  String get spotlightParticipant =>
      isTamil ? 'சிறப்பு கவனத்தில் வை' : 'Spotlight';
  String get clearSpotlight =>
      isTamil ? 'கவனத்தை நீக்கு' : 'Clear Spotlight';
  String get hostApprovedStage => isTamil
      ? 'நடத்துநர் உங்களை மேடைக்கு அழைத்துள்ளார்!'
      : 'The host invited you onto the stage!';
  String get hostMovedAudience => isTamil
      ? 'நீங்கள் பார்வையாளர் வரிசைக்கு மாற்றப்பட்டீர்கள்.'
      : 'You were moved back to the audience.';
  String get curtainOpening =>
      isTamil ? 'திரை திறக்கிறது...' : 'Opening the curtains...';
  String get curtainClosing =>
      isTamil ? 'நன்றி! மீண்டும் சந்திப்போம்.' : 'Thank you for gathering at Arangam.';
}
