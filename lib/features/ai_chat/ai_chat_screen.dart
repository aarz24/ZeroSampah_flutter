import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'gemini_service.dart';
import '../../core/utils/image_optimizer.dart';

class AiChatScreen extends ConsumerStatefulWidget {
  const AiChatScreen({super.key});

  @override
  ConsumerState<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends ConsumerState<AiChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isLoading = false;

  static const _quickActions = [
    {
      'icon': Icons.search,
      'label': 'Identifikasi Sampah',
      'prompt':
          'Bagaimana cara mengidentifikasi jenis-jenis sampah dengan benar?',
    },
    {
      'icon': Icons.recycling,
      'label': 'Tips Daur Ulang',
      'prompt': 'Berikan tips praktis mendaur ulang sampah di rumah',
    },
    {
      'icon': Icons.eco,
      'label': 'Dampak Lingkungan',
      'prompt':
          'Jelaskan dampak sampah terhadap lingkungan dan cara mengatasinya',
    },
    {
      'icon': Icons.compost,
      'label': 'Buat Kompos',
      'prompt': 'Bagaimana cara membuat kompos dari sampah dapur?',
    },
  ];

  @override
  void initState() {
    super.initState();
    // Add welcome message if empty
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final messages = ref.read(chatMessagesProvider);
      if (messages.isEmpty) {
        ref
            .read(chatMessagesProvider.notifier)
            .addMessage(
              ChatMessage(
                text:
                    'Halo! 👋 Saya **EcoBot**, asisten AI pengelolaan sampah.\n\n'
                    'Saya bisa membantu kamu:\n'
                    '🔍 Mengidentifikasi jenis sampah\n'
                    '♻️ Tips daur ulang\n'
                    '🌱 Edukasi lingkungan\n'
                    '📸 Analisis foto sampah\n\n'
                    'Tanya apa saja atau kirim foto sampah untuk dianalisis!',
                isUser: false,
              ),
            );
      }
    });
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      Future.delayed(const Duration(milliseconds: 100), () {
        if (!mounted || !_scrollController.hasClients) return;
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
    }
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    final notifier = ref.read(chatMessagesProvider.notifier);
    notifier.addMessage(ChatMessage(text: text, isUser: true));
    _messageController.clear();
    _scrollToBottom();

    setState(() => _isLoading = true);

    final gemini = ref.read(geminiServiceProvider);
    final response = await gemini.sendMessage(text);

    if (!mounted) return;
    notifier.addMessage(ChatMessage(text: response, isUser: false));
    setState(() => _isLoading = false);
    _scrollToBottom();
  }

  Future<void> _sendImage() async {
    CapturedPhotoMeta? image;
    try {
      image = await ImageOptimizer.pickAndOptimizeImage(
        source: ImageSource.camera,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto belum dapat dibuka. Coba ambil ulang.'),
          ),
        );
      }
    }
    if (image == null || !mounted) return;

    final notifier = ref.read(chatMessagesProvider.notifier);
    notifier.addMessage(
      ChatMessage(
        text: '📸 Menganalisis gambar sampah...',
        isUser: true,
        imageBytes: image.bytes,
      ),
    );
    _scrollToBottom();

    setState(() => _isLoading = true);

    final gemini = ref.read(geminiServiceProvider);
    final response = await gemini.analyzeImage(image.file);

    if (!mounted) return;
    notifier.addMessage(ChatMessage(text: response, isUser: false));
    setState(() => _isLoading = false);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(chatMessagesProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: Colors.white,
              child: Text('🤖', style: TextStyle(fontSize: 18)),
            ),
            SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'EcoBot',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text('Asisten AI Sampah', style: TextStyle(fontSize: 11)),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Hapus percakapan',
            onPressed: () {
              ref.read(chatMessagesProvider.notifier).clear();
              // Re-add welcome message
              ref
                  .read(chatMessagesProvider.notifier)
                  .addMessage(
                    ChatMessage(
                      text:
                          'Halo! 👋 Saya **EcoBot**, asisten AI pengelolaan sampah.\n\n'
                          'Tanya apa saja atau kirim foto sampah!',
                      isUser: false,
                    ),
                  );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Quick actions
          if (messages.length <= 1)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              height: 56,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _quickActions.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final action = _quickActions[index];
                  return ActionChip(
                    avatar: Icon(action['icon'] as IconData, size: 18),
                    label: Text(
                      action['label'] as String,
                      style: const TextStyle(fontSize: 12),
                    ),
                    onPressed: () => _sendMessage(action['prompt'] as String),
                    backgroundColor: colorScheme.secondaryContainer,
                  );
                },
              ),
            ),

          // Messages
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: messages.length + (_isLoading ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == messages.length && _isLoading) {
                  return _buildTypingIndicator(colorScheme);
                }
                return _buildMessageBubble(messages[index], colorScheme);
              },
            ),
          ),

          // Input
          Container(
            decoration: BoxDecoration(
              color: colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            padding: EdgeInsets.only(
              left: 12,
              right: 8,
              top: 8,
              bottom: 8 + MediaQuery.of(context).padding.bottom,
            ),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    Icons.camera_alt_outlined,
                    color: colorScheme.primary,
                  ),
                  tooltip: 'Foto sampah',
                  onPressed: _isLoading ? null : _sendImage,
                ),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Tanya tentang sampah...',
                      filled: true,
                      fillColor: colorScheme.surfaceContainerHighest.withValues(
                        alpha: 0.5,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      isDense: true,
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: _isLoading ? null : _sendMessage,
                    enabled: !_isLoading,
                  ),
                ),
                const SizedBox(width: 4),
                IconButton.filled(
                  icon: const Icon(Icons.send_rounded, size: 20),
                  onPressed: _isLoading
                      ? null
                      : () => _sendMessage(_messageController.text),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message, ColorScheme colorScheme) {
    final isUser = message.isUser;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            const CircleAvatar(
              radius: 14,
              child: Text('🤖', style: TextStyle(fontSize: 14)),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isUser
                    ? colorScheme.primary
                    : colorScheme.secondaryContainer,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isUser ? 16 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message.imageBytes != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        message.imageBytes!,
                        height: 150,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                  Text(
                    message.text,
                    style: TextStyle(
                      color: isUser
                          ? colorScheme.onPrimary
                          : colorScheme.onSecondaryContainer,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isUser) const SizedBox(width: 20),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 14,
            child: Text('🤖', style: TextStyle(fontSize: 14)),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: colorScheme.secondaryContainer,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomRight: Radius.circular(16),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colorScheme.onSecondaryContainer,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'EcoBot sedang mengetik...',
                  style: TextStyle(
                    color: colorScheme.onSecondaryContainer,
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
