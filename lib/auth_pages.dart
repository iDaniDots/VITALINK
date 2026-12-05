import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'accounts.dart';
import 'visual.dart' show AppBrand;
import 'main.dart' show PageBody, Heading, Note, Home, push;
import 'state.dart';

String accountMessage(Object error) => error is AccountFailure ? error.message :
  'No se pudo completar la solicitud. Revisa tu conexión e inténtalo de nuevo.';

class Access extends StatefulWidget {
  const Access({super.key, required this.state, required this.register});
  final AppState state;
  final bool register;
  @override
  State<Access> createState() => _AccessState();
}

class _AccessState extends State<Access> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmation = TextEditingController();
  bool hidden = true, confirmHidden = true, busy = false;
  String? error;
  @override
  void dispose() {
    name.dispose(); email.dispose(); password.dispose(); confirmation.dispose();
    super.dispose();
  }
  Future<void> enter({bool google = false}) async {
    if (busy || (!google && !(form.currentState?.validate() ?? false))) return;
    FocusScope.of(context).unfocus();
    setState(() { busy = true; error = null; });
    try {
      final accounts = widget.state.accounts;
      final identity = google ? await accounts.googleLogin() : widget.register ?
        await accounts.register(name.text.trim(), email.text.trim(), password.text) :
        await accounts.login(email.text.trim(), password.text);
      await widget.state.enterAccount(identity);
      if (!mounted) return;
      TextInput.finishAutofillContext();
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute<void>(
        builder: (_) => Home(state: widget.state)), (_) => false);
    } catch (e) {
      if (mounted) setState(() => error = accountMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
  @override
  Widget build(BuildContext context) => PopScope(canPop: !busy, child: Scaffold(
    appBar: AppBar(title: Text(widget.register ? 'Crear cuenta' : 'Iniciar sesión')),
    body: PageBody(children: [
      Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const AppBrand(large: true), const SizedBox(height: 24),
          Heading(widget.register ? 'Tu aprendizaje comienza aquí' : 'Qué gusto verte'),
          Text(widget.register ? 'Crea tu cuenta para tener tu propio perfil en VITALINK.' :
            'Entra a tu cuenta y continúa practicando.'),
          const SizedBox(height: 20),
          OutlinedButton(key: const ValueKey('google-sign-in'),
            onPressed: busy ? null : () => enter(google: true),
            child: const Wrap(alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center, spacing: 12, runSpacing: 6,
              children: [
                Text('G', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: Color(0xFF4285F4))),
                Text('Continuar con Google', textAlign: TextAlign.center),
              ])),
          const Padding(padding: EdgeInsets.symmetric(vertical: 20),
            child: Text('o con tu correo', textAlign: TextAlign.center)),
          AutofillGroup(child: Form(key: form, child: Column(children: [
            if (widget.register) ...[
              TextFormField(key: const ValueKey('account-name'), controller: name, enabled: !busy,
                autofillHints: const [AutofillHints.nickname], maxLength: 32,
                textCapitalization: TextCapitalization.words, textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Nombre o alias', prefixIcon: Icon(Icons.person_outline)),
                validator: (v) => (v ?? '').trim().length < 2 ? 'Escribe al menos 2 caracteres.' : null),
              const SizedBox(height: 14),
            ],
            TextFormField(key: const ValueKey('account-email'), controller: email, enabled: !busy,
              keyboardType: TextInputType.emailAddress, textInputAction: TextInputAction.next,
              autocorrect: false, autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Correo electrónico', hintText: 'tucorreo@ejemplo.com',
                prefixIcon: Icon(Icons.mail_outline)),
              validator: (v) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch((v ?? '').trim()) ?
                null : 'Escribe un correo electrónico válido.'),
            const SizedBox(height: 14),
            TextFormField(key: const ValueKey('account-password'), controller: password, enabled: !busy,
              obscureText: hidden, autocorrect: false, enableSuggestions: false,
              autofillHints: [widget.register ? AutofillHints.newPassword : AutofillHints.password],
              textInputAction: widget.register ? TextInputAction.next : TextInputAction.done,
              onFieldSubmitted: (_) { if (!widget.register) enter(); },
              decoration: InputDecoration(labelText: 'Contraseña',
                helperText: widget.register ? 'Usa al menos 8 caracteres.' : null,
                helperMaxLines: 3, errorMaxLines: 3,
                prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(
                  tooltip: hidden ? 'Mostrar contraseña' : 'Ocultar contraseña',
                  onPressed: busy ? null : () => setState(() => hidden = !hidden),
                  icon: Icon(hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined))),
              validator: (v) => (v ?? '').isEmpty ? 'Escribe tu contraseña.' :
                widget.register && v!.length < 8 ? 'Usa al menos 8 caracteres.' : null),
            if (widget.register) ...[
              const SizedBox(height: 14),
              TextFormField(key: const ValueKey('account-confirmation'), controller: confirmation,
                enabled: !busy, obscureText: confirmHidden, autocorrect: false, enableSuggestions: false,
                textInputAction: TextInputAction.done, onFieldSubmitted: (_) => enter(),
                decoration: InputDecoration(labelText: 'Confirmar contraseña', prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(tooltip: confirmHidden ? 'Mostrar confirmación' : 'Ocultar confirmación',
                    onPressed: busy ? null : () => setState(() => confirmHidden = !confirmHidden),
                    icon: Icon(confirmHidden ? Icons.visibility_outlined : Icons.visibility_off_outlined))),
                validator: (v) => v != password.text ? 'Las contraseñas no coinciden.' :
                  (v ?? '').isEmpty ? 'Confirma tu contraseña.' : null),
            ],
            if (!widget.register) Align(alignment: Alignment.centerRight, child: TextButton(
              onPressed: busy ? null : () => push(context, PasswordRecovery(state: widget.state, initialEmail: email.text)),
              child: const Text('Olvidé mi contraseña'))),
            if (error != null) Padding(padding: const EdgeInsets.symmetric(vertical: 12),
              child: Semantics(liveRegion: true, child: Text(error!, key: const ValueKey('account-error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error)))),
            const SizedBox(height: 18),
            SizedBox(width: double.infinity, child: FilledButton(key: const ValueKey('account-submit'),
              onPressed: busy ? null : () => enter(), child: busy ? const SizedBox(width: 22, height: 22,
                child: CircularProgressIndicator(strokeWidth: 2, semanticsLabel: 'Conectando con tu cuenta')) :
                Text(widget.register ? 'Crear cuenta' : 'Iniciar sesión'))),
          ]))),
          const SizedBox(height: 12),
          TextButton(onPressed: busy ? null : () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
            builder: (_) => Access(state: widget.state, register: !widget.register))),
            child: Text(widget.register ? 'Ya tengo cuenta · Iniciar sesión' : 'No tengo cuenta · Registrarme')),
          const Note('Tu perfil y tus resultados se guardan por cuenta en este dispositivo. El progreso todavía no se sincroniza entre dispositivos.'),
        ]))),
    ])));
}

class PasswordRecovery extends StatefulWidget {
  const PasswordRecovery({super.key, required this.state, this.initialEmail = ''});
  final AppState state;
  final String initialEmail;
  @override
  State<PasswordRecovery> createState() => _PasswordRecoveryState();
}
class _PasswordRecoveryState extends State<PasswordRecovery> {
  final form = GlobalKey<FormState>();
  late final email = TextEditingController(text: widget.initialEmail);
  bool busy = false, sent = false;
  String? error;
  @override
  void dispose() { email.dispose(); super.dispose(); }
  Future<void> send() async {
    if (busy || !(form.currentState?.validate() ?? false)) return;
    setState(() { busy = true; error = null; });
    try {
      await widget.state.accounts.resetPassword(email.text);
      if (mounted) setState(() => sent = true);
    } catch (e) { if (mounted) setState(() => error = accountMessage(e)); }
    finally { if (mounted) setState(() => busy = false); }
  }
  @override
  Widget build(BuildContext context) => PopScope(canPop: !busy, child: Scaffold(
    appBar: AppBar(title: const Text('Recuperar contraseña')),
    body: PageBody(children: [
      const Heading('Vuelve a tu cuenta'),
      if (sent) ...[
        const Icon(Icons.mark_email_read_outlined, size: 56), const SizedBox(height: 18),
        const Text('Si este correo tiene una cuenta compatible, recibirás un enlace para cambiar la contraseña. Revisa también la carpeta de spam.'),
        const SizedBox(height: 20),
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Volver a iniciar sesión')),
      ] else ...[
        const Text('Escribe el correo con el que creaste tu cuenta.'), const SizedBox(height: 18),
        Form(key: form, child: TextFormField(controller: email, enabled: !busy,
          keyboardType: TextInputType.emailAddress, autocorrect: false,
          decoration: const InputDecoration(labelText: 'Correo electrónico'),
          validator: (v) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch((v ?? '').trim()) ?
            null : 'Escribe un correo electrónico válido.')),
        if (error != null) Padding(padding: const EdgeInsets.symmetric(vertical: 12),
          child: Semantics(liveRegion: true, child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)))),
        const SizedBox(height: 20),
        FilledButton(onPressed: busy ? null : send,
          child: Text(busy ? 'Enviando…' : 'Enviar enlace de recuperación')),
      ],
    ])));
}
