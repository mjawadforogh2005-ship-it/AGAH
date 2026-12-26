
import 'package:web/web.dart' as web;

bool get granted {
  try {
    return web.Notification.permission == 'granted';
  } catch (_) {
    return false;
  }
}

Future<bool> request() async {
  try {
    if (!granted) await web.Notification.requestPermission().toDart;
    return granted;
  } catch (_) {
    return false;
  }
}

void notify(String title, String body, String key) {
  if (!granted) return;
  try {
    web.Notification(
      title,
      web.NotificationOptions(body: body, tag: key, icon: 'icons/Icon-192.png'),
    );
  } catch (_) {
    // Some mobile browsers only support service-worker notifications.
  }
}
