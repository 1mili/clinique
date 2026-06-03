import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../config.dart';
import 'package:clinique_chat/l10n/app_localizations.dart';
import '../services/chat_service.dart';
import '../services/storage_service.dart';
import '../services/database_service.dart';
import '../services/typing_service.dart';
import '../services/presence_service.dart';
import '../widgets/forward_dialog.dart';

class ChatScreen extends StatefulWidget {
  final String doctorId;
  final String doctorName;
  final String? doctorAvatar;
  final bool isGroup;

  const ChatScreen({
    super.key,
    required this.doctorId,
    required this.doctorName,
    this.doctorAvatar,
    this.isGroup = false,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _msgCtl = TextEditingController();
  final _focusNode = FocusNode();
  final _chat = ChatService();
  final _storage = StorageService();
  final _db = DatabaseService();
  final _scrollCtl = ScrollController();
  final _picker = ImagePicker();
  final _audioRecorder = AudioRecorder();
  final _audioPlayer = AudioPlayer();
  final _typingService = TypingService();
  Stream<List<Map<String, dynamic>>>? _messagesStream;
  List<Map<String, dynamic>> _groupMembers = [];
  String? _currentUserId;
  bool _showSearch = false;
  bool _isRecording = false;
  bool _isPlaying = false;
  bool _typing = false;
  Timer? _typingTimer;
  Timer? _recordingTimer;
  StreamSubscription? _typingSub;
  StreamSubscription? _playerCompleteSub;
  StreamSubscription? _messagesSub;
  int _recordingElapsed = 0;
  DateTime? _recordingStarted;
  bool _showMentions = false;
  String _mentionQuery = '';
  String _typingUser = '';
  Map<String, dynamic>? _replyTo;
  bool _isOnline = false;
  StreamSubscription? _presenceSub;

  @override
  void initState() {
    super.initState();
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      _currentUserId = user.id;
      _messagesStream = widget.isGroup
          ? _chat.getGroupMessages(widget.doctorId)
          : _chat.getPrivateMessages(user.id, widget.doctorId);
      if (widget.isGroup) _loadGroupMembers();
      if (!widget.isGroup) _chat.markAsRead(user.id, widget.doctorId);
    }
    _msgCtl.addListener(_onTextChanged);
    _typingService.subscribe(widget.doctorId);
    _typingSub = _typingService.typingStream.listen((payload) {
      final isTyping = payload['is_typing'] as bool? ?? false;
      if (mounted) {
        setState(() => _typingUser = isTyping ? 'someone' : '');
      }
    });
    if (!widget.isGroup) {
      final p = PresenceService();
      _isOnline = p.currentOnline.contains(widget.doctorId);
      _presenceSub = p.onlineUsers.listen((ids) {
        if (mounted) setState(() => _isOnline = ids.contains(widget.doctorId));
      });
    }
    if (_messagesStream != null) {
      _messagesSub = _messagesStream!.listen((_) {
        if (mounted) _scrollToBottom();
      });
    }
  }

  @override
  void dispose() {
    _msgCtl.removeListener(_onTextChanged);
    _msgCtl.dispose();
    _focusNode.dispose();
    _scrollCtl.dispose();
    _recordingTimer?.cancel();
    _typingTimer?.cancel();
    _typingSub?.cancel();
    _presenceSub?.cancel();
    _messagesSub?.cancel();
    _playerCompleteSub?.cancel();
    _audioPlayer.stop();
    _audioPlayer.dispose();
    _audioRecorder.dispose();
    _typingService.dispose();
    super.dispose();
  }

  void _loadGroupMembers() {
    _db.getGroupMembers(widget.doctorId).then((members) {
      if (mounted) setState(() => _groupMembers = members);
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtl.hasClients) {
        _scrollCtl.animateTo(
          _scrollCtl.position.maxScrollExtent,
          duration: AppConfig.medDuration,
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _onTextChanged() {
    final text = _msgCtl.text;
    final cursorPos = _msgCtl.selection.baseOffset;
    if (cursorPos < 0) return;

    final textBefore =
        cursorPos <= text.length ? text.substring(0, cursorPos) : text;
    final atIndex = textBefore.lastIndexOf('@');
    if (atIndex >= 0 && (atIndex == 0 || textBefore[atIndex - 1] == ' ')) {
      final query = textBefore.substring(atIndex + 1);
      if (!query.contains(' ') && query.length <= 30) {
        if (mounted) {
          setState(() {
            _showMentions = true;
            _mentionQuery = query;
          });
        }
        return;
      }
    }
    if (_showMentions) setState(() => _showMentions = false);

    if (!_typing) {
      _typing = true;
      _sendTypingEvent(true);
    }
    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(seconds: 2), () {
      _typing = false;
      _sendTypingEvent(false);
    });
  }

  void _sendTypingEvent(bool isTyping) {
    if (isTyping) {
      _typingService.startTyping(widget.doctorId);
    } else {
      _typingService.stopTyping(widget.doctorId);
    }
  }

  void _insertMention(Map<String, dynamic> member) {
    final name = member['profile']?['full_name'] as String? ??
        member['full_name'] as String? ??
        '';
    final text = _msgCtl.text;
    final cursorPos = _msgCtl.selection.baseOffset;
    final textBefore = text.substring(0, cursorPos);
    final atIndex = textBefore.lastIndexOf('@');
    if (atIndex < 0) return;
    final before = text.substring(0, atIndex);
    final after = text.substring(cursorPos);
    final replacement = '@$name ';
    _msgCtl.text = before + replacement + after;
    _msgCtl.selection =
        TextSelection.collapsed(offset: before.length + replacement.length);
    setState(() => _showMentions = false);
  }

  void _sendText() {
    final text = _msgCtl.text.trim();
    if (text.isEmpty) return;
    var mentions = _extractMentions(text);
    var finalText = text;
    if (widget.isGroup && text.contains('@all')) {
      final names = _groupMembers.map((m) {
        final p = m['profile'] as Map<String, dynamic>?;
        return p?['full_name'] as String? ?? '';
      }).where((n) => n.isNotEmpty).toList();
      final allIds =
          _groupMembers.map((m) => m['user_id'] as String).toList();
      mentions = [...mentions, ...allIds];
      finalText = text.replaceAll('@all', names.join(', '));
    }
    if (widget.isGroup) {
      _chat.sendMessage(
          content: finalText,
          groupId: widget.doctorId,
          mentions: mentions.isNotEmpty ? mentions : null,
          replyToId: _replyTo?['id'] as String?);
    } else {
      _chat.sendMessage(
          content: text,
          receiverId: widget.doctorId,
          replyToId: _replyTo?['id'] as String?);
    }
    _msgCtl.clear();
    _typingTimer?.cancel();
    _sendTypingEvent(false);
    _clearReply();
  }

  void _showMessageActions(Map<String, dynamic> msg) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: AppConfig.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.reply_rounded,
                    color: AppConfig.primaryColor, size: 18),
              ),
              title: Text(AppLocalizations.of(context)!.reply),
              onTap: () {
                Navigator.pop(ctx);
                _setReply(msg);
              },
            ),
            ListTile(
              leading: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: AppConfig.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.forward_rounded,
                    color: AppConfig.primaryColor, size: 18),
              ),
              title: Text(AppLocalizations.of(context)!.forward),
              onTap: () {
                Navigator.pop(ctx);
                showDialog(
                  context: context,
                  builder: (_) => ForwardDialog(message: msg),
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _setReply(Map<String, dynamic> msg) {
    setState(() => _replyTo = msg);
    _focusNode.requestFocus();
  }

  void _clearReply() {
    setState(() => _replyTo = null);
  }

  List<String> _extractMentions(String text) {
    final regex = RegExp(r'@(\w+\s?\w*)');
    return regex.allMatches(text).map((m) => m.group(1)!.trim()).toList();
  }

  Future<void> _pickImage() async {
    final x = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1920,
      maxHeight: 1920,
    );
    if (x == null) return;
    final url = await _storage.uploadImage(File(x.path));
    if (widget.isGroup) {
      _chat.sendMessage(
          content: '📷 Image',
          groupId: widget.doctorId,
          fileUrl: url,
          fileType: 'image',
          type: 'image');
    } else {
      _chat.sendMessage(
          content: '📷 Image',
          receiverId: widget.doctorId,
          fileUrl: url,
          fileType: 'image',
          type: 'image');
    }
  }

  Future<void> _pickFile() async {
    final x = await FilePicker.platform.pickFiles();
    if (x == null || x.files.isEmpty) return;
    final f = x.files.first;
    if (f.path == null) return;
    final url = await _storage.uploadFile(File(f.path!));
    final isImage = f.extension != null &&
        ['jpg', 'jpeg', 'png', 'gif', 'webp']
            .contains(f.extension!.toLowerCase());
    if (widget.isGroup) {
      _chat.sendMessage(
          content: f.name,
          groupId: widget.doctorId,
          fileUrl: url,
          fileType: f.extension,
          fileName: f.name,
          fileSize: f.size,
          type: isImage ? 'image' : 'file');
    } else {
      _chat.sendMessage(
          content: f.name,
          receiverId: widget.doctorId,
          fileUrl: url,
          fileType: f.extension,
          fileName: f.name,
          fileSize: f.size,
          type: isImage ? 'image' : 'file');
    }
  }

  Future<void> _startRecording() async {
    final hasPermission = await _audioRecorder.hasPermission();
    if (!hasPermission) return;
    final path =
        '${Directory.systemTemp.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _audioRecorder
        .start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
    if (mounted) {
      setState(() {
        _isRecording = true;
        _recordingStarted = DateTime.now();
        _recordingElapsed = 0;
      });
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordingElapsed++);
      });
    }
  }

  Future<void> _stopRecording() async {
    _recordingTimer?.cancel();
    _recordingTimer = null;
    final path = await _audioRecorder.stop();
    if (path == null) return;
    final file = File(path);
    if (!await file.exists()) return;
    final secs = _recordingStarted != null
        ? DateTime.now().difference(_recordingStarted!).inSeconds
        : 0;
    final url = await _storage.uploadVoice(file);
    if (widget.isGroup) {
      _chat.sendMessage(
          content: '🎤 Voice',
          groupId: widget.doctorId,
          voiceUrl: url,
          voiceDuration: secs.toDouble(),
          type: 'voice');
    } else {
      _chat.sendMessage(
          content: '🎤 Voice',
          receiverId: widget.doctorId,
          voiceUrl: url,
          voiceDuration: secs.toDouble(),
          type: 'voice');
    }
    if (mounted) {
      setState(() {
        _isRecording = false;
        _recordingStarted = null;
        _recordingElapsed = 0;
      });
    }
  }

  Future<void> _playVoice(String url) async {
    if (_isPlaying) {
      await _audioPlayer.stop();
      setState(() => _isPlaying = false);
      return;
    }
    setState(() => _isPlaying = true);
    await _audioPlayer.play(UrlSource(url));
    _playerCompleteSub?.cancel();
    _playerCompleteSub = _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _isPlaying = false);
    });
  }

  void _showAttachmentSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _attachmentButton(
                  Icons.image_rounded, AppLocalizations.of(ctx)!.gallery, () {
                Navigator.pop(ctx);
                _pickImage();
              }),
              _attachmentButton(Icons.description_rounded,
                  AppLocalizations.of(ctx)!.file, () {
                Navigator.pop(ctx);
                _pickFile();
              }),
              _attachmentButton(
                  Icons.mic_rounded,
                  _isRecording
                      ? AppLocalizations.of(ctx)!.stop
                      : AppLocalizations.of(ctx)!.voice, () {
                Navigator.pop(ctx);
                if (_isRecording) {
                  _stopRecording();
                } else {
                  _startRecording();
                }
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _attachmentButton(
      IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppConfig.primaryGradientStart,
                  AppConfig.primaryGradientEnd,
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppConfig.primaryColor.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppConfig.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              backgroundImage: widget.doctorAvatar != null
                  ? CachedNetworkImageProvider(widget.doctorAvatar!)
                  : null,
              child: widget.doctorAvatar == null
                  ? Icon(widget.isGroup ? Icons.group : Icons.person,
                      color: Colors.white, size: 20)
                  : null,
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.doctorName,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
                Text(
                  _typingUser.isNotEmpty
                      ? l10n.typing
                      : (widget.isGroup
                          ? l10n.group
                          : (_isOnline ? l10n.online : l10n.offline)),
                  style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.8)),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
              icon: const Icon(Icons.search_rounded),
              onPressed: () =>
                  setState(() => _showSearch = !_showSearch)),
          IconButton(
              icon: const Icon(Icons.more_vert_rounded),
              onPressed: () {}),
        ],
      ),
      body: Column(
        children: [
          if (_isRecording)
            Container(
              padding: const EdgeInsets.all(12),
              color: AppConfig.accentColor.withValues(alpha: 0.1),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                        color: AppConfig.accentColor,
                        shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 10),
                  Text(
                      '${l10n.recording} ${_formatDuration(_recordingElapsed)}',
                      style: TextStyle(
                          color: AppConfig.accentColor,
                          fontWeight: FontWeight.w600)),
                  const Spacer(),
                  GestureDetector(
                    onTap: _stopRecording,
                    child: const Icon(Icons.stop_rounded,
                        color: AppConfig.accentColor),
                  ),
                ],
              ),
            ),
          if (_showSearch) _buildSearchBar(),
          Expanded(child: _buildMessages()),
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    final ctl = TextEditingController();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      color: Theme.of(context).colorScheme.surface,
      child: TextField(
        controller: ctl,
        autofocus: true,
        decoration: InputDecoration(
          hintText: AppLocalizations.of(context)!.searchMessages,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                ctl.clear();
                setState(() => _showSearch = false);
              }),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none),
          filled: true,
          fillColor: Theme.of(context).colorScheme.surface,
        ),
        onSubmitted: (q) async {
          final user = Supabase.instance.client.auth.currentUser;
          if (user == null || q.length < 2) return;
          List<Map<String, dynamic>> results;
          if (widget.isGroup) {
            results = await _chat.searchGroupMessages(widget.doctorId, q);
          } else {
            results = await _chat.searchMessages(user.id, q);
          }
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text(AppLocalizations.of(context)!
                      .resultsFound(results.length))),
            );
          }
        },
      ),
    );
  }

  Widget _buildMessages() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _messagesStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Text(
                '${AppLocalizations.of(context)!.errorGeneric}: ${snapshot.error}',
                style: const TextStyle(color: AppConfig.textSecondary)),
          );
        }
        final messages = snapshot.data ?? [];
        if (messages.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.chat_bubble_outline,
                    size: 60,
                    color: AppConfig.textLight.withValues(alpha: 0.5)),
                const SizedBox(height: 12),
                Text(AppLocalizations.of(context)!.noMessagesYet,
                    style: TextStyle(
                        color: AppConfig.textSecondary, fontSize: 16)),
                Text(AppLocalizations.of(context)!.sendMessageToStart,
                    style: TextStyle(
                        color: AppConfig.textLight, fontSize: 13)),
              ],
            ),
          );
        }
        return GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: ListView.builder(
            controller: _scrollCtl,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            itemCount: messages.length,
            itemBuilder: (context, index) {
              final msg = messages[index];
              final isMe = msg['sender_id'] == _currentUserId;
              return GestureDetector(
                onLongPress: () => _showMessageActions(msg),
                child: _MessageBubble(
                  message: msg,
                  isMe: isMe,
                  showSender: widget.isGroup && !isMe,
                  onPlayVoice: (url) => _playVoice(url),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildInputBar() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_showMentions && _groupMembers.isNotEmpty)
          _buildMentionOverlay(),
        if (_replyTo != null)
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            color: AppConfig.primaryColor.withValues(alpha: 0.06),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(AppLocalizations.of(context)!.replyTo,
                          style: TextStyle(
                              fontSize: 11,
                              color: AppConfig.primaryColor,
                              fontWeight: FontWeight.w600)),
                      Text(
                        _replyTo!['content'] as String? ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: _clearReply,
                  child: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, -2)),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.add_circle_outline,
                      color: AppConfig.primaryColor),
                  onPressed: _showAttachmentSheet,
                ),
                Expanded(
                  child: TextField(
                    controller: _msgCtl,
                    focusNode: _focusNode,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendText(),
                    decoration: InputDecoration(
                      hintText: AppLocalizations.of(context)!.typeMessage,
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surface,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: AppConfig.primaryColor
                              .withValues(alpha: 0.2),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: Colors.grey.withValues(alpha: 0.15),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color:
                              AppConfig.primaryColor.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: _sendText,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppConfig.primaryGradientStart,
                          AppConfig.primaryGradientEnd,
                        ],
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color:
                              AppConfig.primaryColor.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.send_rounded,
                        color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMentionOverlay() {
    final filtered = _groupMembers.where((m) {
      final profile = m['profile'] as Map<String, dynamic>?;
      final name = profile?['full_name'] as String? ?? '';
      return name.toLowerCase().contains(_mentionQuery.toLowerCase());
    }).toList();

    if (filtered.isEmpty) return const SizedBox.shrink();

    return Container(
      constraints: const BoxConstraints(maxHeight: 200),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, -2)),
        ],
      ),
      child: ListView.separated(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 4),
        itemCount: filtered.length,
        separatorBuilder: (_, _) => const Divider(height: 1, indent: 56),
        itemBuilder: (_, i) {
          final m = filtered[i];
          final profile = m['profile'] as Map<String, dynamic>?;
          final name = profile?['full_name'] as String? ?? '';
          final role = profile?['role'] as String? ?? '';
          final avatar = profile?['avatar_url'] as String?;
          return ListTile(
            dense: true,
            leading: CircleAvatar(
              radius: 18,
              backgroundImage: avatar != null
                  ? CachedNetworkImageProvider(avatar)
                  : null,
              child: avatar == null
                  ? Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
                      style: const TextStyle(fontSize: 14))
                  : null,
            ),
            title: Text(name,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 14)),
            subtitle: Text(role, style: const TextStyle(fontSize: 12)),
            onTap: () => _insertMention(m),
          );
        },
      ),
    );
  }

  String _formatDuration(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

// =============================================================
// MESSAGE BUBBLE
// =============================================================
class _MessageBubble extends StatelessWidget {
  final Map<String, dynamic> message;
  final bool isMe;
  final bool showSender;
  final void Function(String url)? onPlayVoice;

  const _MessageBubble({
    required this.message,
    required this.isMe,
    this.showSender = false,
    this.onPlayVoice,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final content = message['content'] as String? ?? '';
    final type = message['type'] as String? ?? 'text';
    final fileUrl = message['file_url'] as String?;
    final voiceUrl = message['voice_url'] as String?;
    final voiceDuration = message['voice_duration'] as double?;
    final sender = message['sender'] as Map<String, dynamic>?;
    final senderName = sender?['full_name'] as String? ?? '';
    final time = message['created_at'] as String?;
    final isForwarded = message['forwarded_from'] != null;

    return Column(
      crossAxisAlignment:
          isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        if (showSender && senderName.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 2),
            child: Text(senderName,
                style: TextStyle(
                    fontSize: 11,
                    color: AppConfig.primaryColor.withValues(alpha: 0.7),
                    fontWeight: FontWeight.w600)),
          ),
        Align(
          alignment:
              isMe ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.72),
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            decoration: BoxDecoration(
              color: isMe
                  ? AppConfig.primaryColor
                  : Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: isMe
                    ? const Radius.circular(18)
                    : const Radius.circular(4),
                bottomRight: isMe
                    ? const Radius.circular(4)
                    : const Radius.circular(18),
              ),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 2)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (type == 'image' && fileUrl != null)
                  GestureDetector(
                    onTap: () => _showImagePreview(context, fileUrl),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: CachedNetworkImage(
                          imageUrl: fileUrl,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) =>
                              const Text('[Image]')),
                    ),
                  )
                else if (type == 'file' && fileUrl != null)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: (isMe
                              ? Colors.white
                              : Theme.of(context).colorScheme.surface)
                          .withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.insert_drive_file_rounded,
                            size: 28, color: Colors.white70),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(content,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 13)),
                        ),
                      ],
                    ),
                  )
                else if (type == 'voice' && voiceUrl != null)
                  GestureDetector(
                    onTap: () => onPlayVoice?.call(voiceUrl),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.play_circle_filled_rounded,
                            color: isMe
                                ? Colors.white
                                : AppConfig.primaryColor,
                            size: 28),
                        const SizedBox(width: 6),
                        Text(
                          voiceDuration != null
                              ? '${voiceDuration.toStringAsFixed(1)}s'
                              : 'Voice',
                          style: TextStyle(
                              color: isMe
                                  ? Colors.white70
                                  : AppConfig.textSecondary,
                              fontSize: 13),
                        ),
                      ],
                    ),
                  )
                else if (type == 'text' || content.isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isForwarded)
                        Text(l10n.forwarded,
                            style: TextStyle(
                                fontSize: 11,
                                color: isMe
                                    ? Colors.white60
                                    : AppConfig.primaryColor,
                                fontWeight: FontWeight.w600)),
                      SelectableText(content,
                          style: TextStyle(
                              color: isMe
                                  ? Colors.white
                                  : Theme.of(context)
                                      .colorScheme.onSurface,
                              fontSize: 15)),
                    ],
                  ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _formatTime(time),
                      style: TextStyle(
                          fontSize: 11,
                          color: isMe
                              ? Colors.white60
                              : AppConfig.textSecondary),
                    ),
                    if (isMe && message['read_at'] != null) ...[
                      const SizedBox(width: 4),
                      const Icon(Icons.done_all_rounded,
                          size: 14, color: Colors.white60),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _formatTime(String? iso) {
    if (iso == null) return '';
    try {
      final dt = DateTime.parse(iso);
      final h =
          dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
      final m = dt.minute.toString().padLeft(2, '0');
      return '$h:$m${dt.hour >= 12 ? 'p' : 'a'}';
    } catch (_) {
      return '';
    }
  }

  void _showImagePreview(BuildContext ctx, String url) {
    showDialog(
      context: ctx,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          fit: StackFit.expand,
          children: [
            InteractiveViewer(
              child: Center(
                child: CachedNetworkImage(
                    imageUrl: url,
                    fit: BoxFit.contain,
                    placeholder: (_, _) => const Center(
                        child: CircularProgressIndicator(
                            color: Colors.white)),
                    errorWidget: (_, _, _) => Center(
                        child: Text(
                            AppLocalizations.of(ctx)!.failedToLoadImage,
                            style: TextStyle(color: Colors.white)))),
              ),
            ),
            Positioned(
              top: 40,
              right: 16,
              child: IconButton(
                icon: const Icon(Icons.close,
                    color: Colors.white, size: 30),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
