// A configuração do Firebase entra na hora de gerar o APK (GitHub Actions),
// lida do arquivo google-services.json. Sem ela o app avisa na tela.
import 'package:firebase_core/firebase_core.dart';

const _apiKey = String.fromEnvironment('FB_API_KEY');
const _appId = String.fromEnvironment('FB_APP_ID');
const _sender = String.fromEnvironment('FB_SENDER_ID');
const _projeto = String.fromEnvironment('FB_PROJECT_ID');
const _bucket = String.fromEnvironment('FB_BUCKET');

bool get firebaseConfigurado => _apiKey.isNotEmpty && _appId.isNotEmpty && _projeto.isNotEmpty;

Future<bool> iniciarFirebase() async {
  if (!firebaseConfigurado) return false;
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: _apiKey, appId: _appId, messagingSenderId: _sender, projectId: _projeto,
      storageBucket: _bucket == '' ? null : _bucket,
    ),
  );
  return true;
}
