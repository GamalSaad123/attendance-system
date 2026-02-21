import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/ai_chat_bloc.dart';

class AiChatPage extends StatefulWidget {
  const AiChatPage({super.key});
  @override
  State<AiChatPage> createState() => _AiChatPageState();
}

class _AiChatPageState extends State<AiChatPage> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() { super.initState(); context.read<AiChatBloc>().add(LoadChatHistory()); }

  @override
  void dispose() { _textController.dispose(); _scrollController.dispose(); super.dispose(); }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) _scrollController.animateTo(_scrollController.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المساعد الذكي'), centerTitle: true, actions: [
        IconButton(icon: const Icon(Icons.refresh), onPressed: () => context.read<AiChatBloc>().add(LoadChatHistory())),
      ]),
      body: Column(children: [
        Expanded(child: BlocConsumer<AiChatBloc, AiChatState>(
          listener: (context, state) { if (state is AiChatLoaded || state is AiChatSending) _scrollToBottom(); },
          builder: (context, state) {
            if (state is AiChatLoading) return const Center(child: CircularProgressIndicator());
            final messages = state is AiChatLoaded ? state.messages : (state is AiChatSending ? state.messages : <Map<String, dynamic>>[]);
            if (messages.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.smart_toy, size: 64, color: AppTheme.primaryColor.withOpacity(0.5)), const SizedBox(height: 16),
              Text('مرحباً! كيف أقدر أساعدك؟', style: TextStyle(fontSize: 18, color: Colors.grey.shade600)),
              const SizedBox(height: 8),
              Text('اسألني عن إجازاتك، راتبك، أو أي شيء 🤖', style: TextStyle(color: Colors.grey.shade500)),
            ]));
            return ListView.builder(controller: _scrollController, padding: const EdgeInsets.all(16), itemCount: messages.length + (state is AiChatSending ? 1 : 0),
              itemBuilder: (context, i) {
                if (i >= messages.length) return const Padding(padding: EdgeInsets.all(8), child: Row(children: [
                  SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)), SizedBox(width: 8), Text('جاري الكتابة...'),
                ]));
                final msg = messages[i];
                final isUser = msg['role'] == 'user';
                return Align(alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                    decoration: BoxDecoration(
                      color: isUser ? AppTheme.primaryColor : Colors.grey.shade100,
                      borderRadius: BorderRadius.only(topLeft: const Radius.circular(16), topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(isUser ? 16 : 4), bottomRight: Radius.circular(isUser ? 4 : 16)),
                    ),
                    child: Text(msg['content'] ?? '', style: TextStyle(color: isUser ? Colors.white : Colors.black87)),
                  ),
                );
              },
            );
          },
        )),
        Container(padding: const EdgeInsets.fromLTRB(16, 8, 8, 8), decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor, border: Border(top: BorderSide(color: Colors.grey.shade300))),
          child: SafeArea(child: Row(children: [
            Expanded(child: TextField(controller: _textController,
              decoration: InputDecoration(hintText: 'اكتب رسالتك...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none), filled: true, fillColor: Colors.grey.shade100, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
              onSubmitted: (_) => _send(),
            )),
            const SizedBox(width: 8),
            CircleAvatar(backgroundColor: AppTheme.primaryColor,
              child: IconButton(icon: const Icon(Icons.send, color: Colors.white, size: 20), onPressed: _send)),
          ])),
        ),
      ]),
    );
  }

  void _send() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    _textController.clear();
    context.read<AiChatBloc>().add(SendMessage(text));
  }
}
