import 'package:equatable/equatable.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/auth_store.dart';
import '../models/user.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => const [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthSuccess extends AuthState {
  const AuthSuccess(this.user);

  final User user;
  String get username => user.name;
  String get email => user.email;

  @override
  List<Object?> get props => [username, email, user.coffeeLevel];
}

class AuthError extends AuthState {
  const AuthError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit() : super(const AuthInitial());

  Future<void> login(String email, String password) async {
    if (state is AuthLoading) return;
    emit(const AuthLoading());
    try {
      final user = await AuthStore.authenticate(email, password);
      if (!isClosed) emit(AuthSuccess(user));
    } on AuthException catch (e) {
      if (!isClosed) emit(AuthError(e.message));
    } catch (_) {
      if (!isClosed) emit(const AuthError('Could not sign in. Please retry.'));
    }
  }
}
