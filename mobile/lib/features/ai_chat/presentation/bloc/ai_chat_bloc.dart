import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/ai_chat_remote_datasource.dart';

abstract class AiChatEvent extends Equatable { @override List<Object?> get props => []; }
class LoadChatHistory extends AiChatEvent {}
class SendMessage extends AiChatEvent {
  final String message;
  SendMessage(this.message);
  @override List<Object?> get props => [message];
}

abstract class AiChatState extends Equatable { @override List<Object?> get props => []; }
class AiChatInitial extends AiChatState {}
class AiChatLoading extends AiChatState {}
class AiChatLoaded extends AiChatState {
  final List<Map<String, dynamic>> messages;
  AiChatLoaded(this.messages);
  @override List<Object?> get props => [messages];
}
class AiChatSending extends AiChatState {
  final List<Map<String, dynamic>> messages;
  AiChatSending(this.messages);
  @override List<Object?> get props => [messages];
}
class AiChatError extends AiChatState {
  final String message;
  AiChatError(this.message);
  @override List<Object?> get props => [message];
}

class AiChatBloc extends Bloc<AiChatEvent, AiChatState> {
  final AiChatRemoteDataSource _ds;
  final List<Map<String, dynamic>> _messages = [];

  AiChatBloc(this._ds) : super(AiChatInitial()) {
    on<LoadChatHistory>((event, emit) async {
      emit(AiChatLoading());
      try {
        final result = await _ds.getHistory();
        final list = result is List ? result : (result is Map ? (result['messages'] ?? result['data'] ?? []) : []);
        _messages.clear();
        for (final m in list) { _messages.add(Map<String, dynamic>.from(m)); }
        emit(AiChatLoaded(List.from(_messages)));
      } catch (e) { emit(AiChatLoaded(List.from(_messages))); }
    });
    on<SendMessage>((event, emit) async {
      _messages.add({'role': 'user', 'content': event.message, 'timestamp': DateTime.now().toIso8601String()});
      emit(AiChatSending(List.from(_messages)));
      try {
        final result = await _ds.sendMessage({'message': event.message});
        final reply = result is Map ? (result['reply'] ?? result['message'] ?? result['content'] ?? '') : result.toString();
        _messages.add({'role': 'assistant', 'content': reply, 'timestamp': DateTime.now().toIso8601String()});
        emit(AiChatLoaded(List.from(_messages)));
      } catch (e) {
        _messages.add({'role': 'assistant', 'content': 'عذراً، حدث خطأ: $e', 'timestamp': DateTime.now().toIso8601String()});
        emit(AiChatLoaded(List.from(_messages)));
      }
    });
  }
}
