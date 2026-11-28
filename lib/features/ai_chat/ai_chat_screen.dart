import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/utils/image_optimizer.dart';
import '../../core/widgets/ui_kit.dart';
import '../../core/widgets/responsive_content_shell.dart';
import 'gemini_service.dart';
import 'widgets/chat_composer_bar.dart';
import 'widgets/chat_markdown_text.dart';
import 'widgets/chat_typing_indicator.dart';

class AiChatScreen extends ConsumerStatefulWidget {
  const AiChatScreen({super.key});
  @override
  ConsumerState<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends ConsumerState<AiChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _busy = false;
  bool _showPrompts = true;
  double _keyboardInset = 0;
  static final _welcome =
      'Halo! Saya **EcoBot**. Tanyakan cara memilah sampah rumah tangga atau kirim foto kemasannya.';
  static const _prompts = [
    (Icons.oil_barrel_outlined, 'Cara olah minyak jelantah'),
    (Icons.compost_outlined, 'Tips kompos di rumah'),
    (Icons.recycling_rounded, 'Cara memilah kemasan'),
  ];
  void _greet() => ref
      .read(chatMessagesProvider.notifier)
      .addMessage(ChatMessage(text: _welcome, isUser: false));
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(chatMessagesProvider).isEmpty) _greet();
    });
  }

  void _latest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final end = _scroll.position.maxScrollExtent;
      if (MediaQuery.disableAnimationsOf(context)) {
        _scroll.jumpTo(end);
      } else {
        _scroll.animateTo(
          end,
          duration: AppMotion.normal,
          curve: AppMotion.curve,
        );
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    if (inset > _keyboardInset) _latest();
    _keyboardInset = inset;
  }

  Future<void> _send(
    String text, {
    ImageSource? source,
    ChatMessage? failedReply,
    bool fromInput = false,
  }) async {
    if (_busy ||
        (text.trim().isEmpty && source == null && failedReply == null)) {
      return;
    }
    setState(() => _busy = true);
    try {
      CapturedPhotoMeta? image;
      if (source != null) {
        image = await ImageOptimizer.pickAndOptimizeImage(source: source);
        if (image == null || !mounted) return;
      }
      final chat = ref.read(chatMessagesProvider.notifier);
      setState(() => _showPrompts = false);
      final request =
          failedReply?.retryFor ??
          ChatMessage(
            text: image == null ? text.trim() : 'Foto sampah',
            isUser: true,
            imageBytes: image?.bytes,
          );
      if (failedReply == null) chat.addMessage(request);
      if (fromInput) _input.clear();
      _latest();
      final reply = await ref.read(geminiServiceProvider).replyTo(request);
      if (!mounted) return;
      if (failedReply == null) {
        chat.addMessage(reply);
      } else {
        chat.replaceMessage(failedReply, reply);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pesan belum selesai diproses. Coba lagi.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _latest();
      }
    }
  }

  Future<void> _choosePhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final s in ImageSource.values)
              ListTile(
                leading: Icon(
                  s == ImageSource.camera
                      ? Icons.photo_camera_outlined
                      : Icons.photo_library_outlined,
                ),
                title: Text(s == ImageSource.camera ? 'Kamera' : 'Galeri'),
                onTap: () => Navigator.pop(context, s),
              ),
          ],
        ),
      ),
    );
    if (source != null && mounted) await _send('', source: source);
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(chatMessagesProvider);
    return Scaffold(
      appBar: AppBar(
        title: Row(
          spacing: 8,
          children: [
            const BrandLogo(size: 32),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('EcoBot'),
                  if (MediaQuery.textScalerOf(context).scale(16) < 24)
                    Text(
                      'Asisten pilah sampah',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Hapus percakapan',
            icon: const Icon(Icons.delete_outline),
            onPressed: _busy
                ? null
                : () async {
                    final ok = await showAppConfirmDialog(
                      context,
                      title: 'Hapus percakapan?',
                      message:
                          'Semua pesan dan foto dalam percakapan ini akan dihapus.',
                      confirm: 'Hapus',
                      destructive: true,
                    );
                    if (ok && mounted) {
                      ref.read(chatMessagesProvider.notifier).clear();
                      setState(() => _showPrompts = true);
                      _greet();
                    }
                  },
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveContentShell(
          maxWidth: 720,
          child: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  controller: _scroll,
                  padding: AppSpacing.cardPadding,
                  itemCount: messages.length + (_busy ? 1 : 0),
                  itemBuilder: (_, i) => i < messages.length
                      ? _Bubble(
                          messages[i],
                          onRetry: _busy
                              ? null
                              : () => _send('', failedReply: messages[i]),
                        )
                      : const ChatTypingIndicator(),
                ),
              ),
              if (_showPrompts)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    spacing: 6,
                    children: [
                      for (final (icon, prompt) in _prompts)
                        ActionChip(
                          avatar: Icon(icon, size: 16),
                          label: Text(prompt),
                          onPressed: _busy ? null : () => _send(prompt),
                        ),
                    ],
                  ),
                ),
              ChatComposerBar(
                input: _input,
                busy: _busy,
                suggestionsVisible: _showPrompts,
                onSuggestions: () =>
                    setState(() => _showPrompts = !_showPrompts),
                onAttach: _choosePhoto,
                onSend: (text) => _send(text, fromInput: true),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.message, {required this.onRetry});
  final ChatMessage message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context),
        c = context.semanticColors,
        own = message.isUser;
    final ink = own ? t.colorScheme.onPrimary : c.textPrimary;
    final time = TimeOfDay.fromDateTime(message.timestamp).format(context);
    return Align(
      alignment: own ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: (MediaQuery.sizeOf(context).width * .82).clamp(0.0, 520.0),
        ),
        margin: const EdgeInsets.only(bottom: 12),
        padding: AppSpacing.cardPadding,
        decoration: BoxDecoration(
          color: own ? t.colorScheme.primary : c.surfaceCard,
          border: Border.all(
            color: own ? t.colorScheme.primary : c.borderSubtle,
          ),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(own ? 16 : 3),
            bottomRight: Radius.circular(own ? 3 : 16),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 5,
          children: [
            if (message.retryFor != null)
              StatusBadge(
                message.retryFor!.imageBytes == null
                    ? 'Panduan offline'
                    : 'Foto belum dianalisis',
                Icons.cloud_off_outlined,
                tone: message.retryFor!.imageBytes == null
                    ? StatusTone.warning
                    : StatusTone.danger,
              ),
            if (message.imageBytes != null)
              ClipRRect(
                borderRadius: AppRadius.circular(8),
                child: Image.memory(
                  message.imageBytes!,
                  height: 140,
                  semanticLabel: 'Foto lampiran',
                ),
              ),
            if (own)
              Text(
                message.text,
                style: t.textTheme.bodyMedium!.copyWith(color: ink),
              )
            else
              ChatMarkdownText(message.text),
            if (message.retryFor != null)
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Coba kirim ulang'),
              ),
            Text(
              time,
              style: t.textTheme.labelSmall!.copyWith(
                color: own ? ink : c.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
