import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/playlist_providers.dart';
import '../../auth/application/auth_providers.dart';

/// Abre o dialogo de entrada por codigo de convite.
///
/// Funcao de alto nivel que o orquestrador pode chamar de qualquer lugar.
Future<void> showJoinByCodeDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const JoinByCodeDialog(),
  );
}

/// Conteudo do dialogo "Entrar por codigo".
///
/// Le o usuario atual de [authStateProvider] e chama
/// `joinByCode` no [playlistRepositoryProvider]. Em caso de codigo invalido
/// (ou qualquer erro) mostra mensagem inline sem fechar o dialogo.
class JoinByCodeDialog extends ConsumerStatefulWidget {
  const JoinByCodeDialog({super.key});

  @override
  ConsumerState<JoinByCodeDialog> createState() => _JoinByCodeDialogState();
}

class _JoinByCodeDialogState extends ConsumerState<JoinByCodeDialog> {
  final _controller = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _controller.text.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() => _error = 'Informe o código');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // Watched in build() para manter o provider assinado; aqui apenas
      // lemos o valor corrente do usuario autenticado.
      final user = ref.read(authStateProvider).value;
      await ref
          .read(playlistRepositoryProvider)
          .joinByCode(code: code, user: user!);

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Código inválido';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mantem o authStateProvider assinado para que o usuario atual esteja
    // disponivel quando submetermos o codigo.
    ref.watch(authStateProvider);

    return AlertDialog(
      title: const Text('Entrar por código'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            enabled: !_loading,
            textCapitalization: TextCapitalization.characters,
            maxLength: 6,
            decoration: InputDecoration(
              labelText: 'Código',
              errorText: _error,
              counterText: '',
            ),
            inputFormatters: [
              UpperCaseTextFormatter(),
            ],
            onSubmitted: (_) => _loading ? null : _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _loading ? null : _submit,
          child: _loading
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Entrar'),
        ),
      ],
    );
  }
}

/// Formatter que converte a entrada para maiusculas em tempo real.
class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}
