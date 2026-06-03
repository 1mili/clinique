// Service Worker for Firebase Cloud Messaging (Web Push)
// Replace with your Firebase project config
const firebaseConfig = {
  apiKey: "YOUR_API_KEY",
  authDomain: "YOUR_PROJECT.firebaseapp.com",
  projectId: "YOUR_PROJECT_ID",
  storageBucket: "YOUR_PROJECT.appspot.com",
  messagingSenderId: "YOUR_SENDER_ID",
  appId: "YOUR_APP_ID",
};

// eslint-disable-next-line no-undef
importScripts("https://www.gstatic.com/firebasejs/11.6.0/firebase-app-compat.js");
// eslint-disable-next-line no-undef
importScripts("https://www.gstatic.com/firebasejs/11.6.0/firebase-messaging-compat.js");

// eslint-disable-next-line no-undef
firebase.initializeApp(firebaseConfig);

// eslint-disable-next-line no-undef
const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  const title = payload.notification?.title ?? payload.data?.title ?? "";
  const body = payload.notification?.body ?? payload.data?.body ?? "";
  const icon = "/favicon.png";

  self.registration.showNotification(title, {
    body,
    icon,
    data: payload.data,
  });
});
