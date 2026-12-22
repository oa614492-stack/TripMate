import 'package:flutter/material.dart';

extension TripMateStrings on BuildContext {
  String tr(String text) =>
      Directionality.of(this) == TextDirection.rtl ? (_ar[text] ?? text) : text;
}

const _ar = {
  'Home': 'الرئيسية',
  'Explore': 'استكشف',
  'Favorites': 'المفضلة',
  'Profile': 'الملف الشخصي',
  'Settings': 'الإعدادات',
  'Personal information': 'البيانات الشخصية',
  'Edit profile': 'تعديل الملف الشخصي',
  'Name': 'الاسم',
  'Email': 'البريد الإلكتروني',
  'Phone number': 'رقم الهاتف',
  'Country': 'الدولة',
  'Not added': 'لم تتم الإضافة',
  'Optional': 'اختياري',
  'Change profile photo': 'تغيير الصورة الشخصية',
  'Remove photo': 'إزالة الصورة',
  'Profile updated': 'تم تحديث الملف الشخصي',
  'Photo updated': 'تم تحديث الصورة',
  'Photo removed': 'تم حذف الصورة',
  'Save': 'حفظ',
  'Cancel': 'إلغاء',
  'Profile unavailable.': 'الملف الشخصي غير متاح.',
  'Retry': 'إعادة المحاولة',
  'Choose a JPEG, PNG or WebP image.': 'اختر صورة JPEG أو PNG أو WebP.',
  'Choose a smaller image.': 'اختر صورة أصغر.',
  'Could not complete this request. Please retry.':
      'تعذر تنفيذ الطلب. حاول مرة أخرى.',
  'Appearance': 'المظهر',
  'Light': 'فاتح',
  'Dark': 'داكن',
  'System': 'إعداد النظام',
  'Notifications': 'الإشعارات',
  'Notifications enabled': 'تم تشغيل الإشعارات',
  'Notifications disabled': 'تم إيقاف الإشعارات',
  'Notification permission not granted': 'لم يتم منح إذن الإشعارات',
  'Notifications require a real Firebase connection.':
      'الإشعارات تتطلب الاتصال بخدمة Firebase.',
  'Language': 'اللغة',
  'Privacy': 'الخصوصية',
  'Change password': 'تغيير كلمة المرور',
  'Send reset link': 'إرسال رابط إعادة التعيين',
  'Sign out': 'تسجيل الخروج',
  'About TripMate': 'عن TripMate',
  'Your travel companion': 'رفيقك في السفر',
  'Profile privacy': 'خصوصية الحساب',
  'Share phone in future trip groups':
      'مشاركة الهاتف في مجموعات الرحلات مستقبلاً',
  'Share country in future trip groups':
      'مشاركة الدولة في مجموعات الرحلات مستقبلاً',
  'Your profile is private. Sharing preferences will be used when trip groups are integrated.':
      'ملفك الشخصي خاص. ستُستخدم تفضيلات المشاركة عند دمج مجموعات الرحلات.',
  'Check profile sync': 'التحقق من مزامنة الحساب',
  'Your profile is synced.': 'تمت مزامنة الحساب.',
  'Profile is not ready yet.': 'الحساب غير جاهز بعد.',
  'A travel planning app for organizing trips and exploring destinations.':
      'تطبيق لتنظيم الرحلات واستكشاف الوجهات.',
  'Reset password': 'إعادة تعيين كلمة المرور',
  'Send a password reset email to your account?':
      'هل تريد إرسال رابط إعادة تعيين كلمة المرور إلى بريد حسابك؟',
  'If an account exists, check your email for a reset link.':
      'تحقق من بريدك الإلكتروني للحصول على رابط إعادة التعيين.',
  'Enter a name between 1 and 60 characters':
      'أدخل اسماً من حرف واحد إلى 60 حرفاً',
  'Enter a valid phone number': 'أدخل رقم هاتف صحيحاً',
  'Enter a valid email': 'أدخل بريداً إلكترونياً صحيحاً',
  'Use at least 8 characters': 'استخدم 8 أحرف على الأقل',
  'Password': 'كلمة المرور',
  'Confirm password': 'تأكيد كلمة المرور',
  'Passwords do not match': 'كلمتا المرور غير متطابقتين',
  'Welcome back': 'مرحباً بعودتك',
  'Sign in to plan your next trip.': 'سجل الدخول لتخطيط رحلتك القادمة.',
  'Enter your password': 'أدخل كلمة المرور',
  'Forgot password?': 'نسيت كلمة المرور؟',
  'Sign in': 'تسجيل الدخول',
  'Signing in.': 'جارٍ تسجيل الدخول...',
  'Create account': 'إنشاء حساب',
  'Your next adventure starts here.': 'مغامرتك القادمة تبدأ هنا.',
  'Creating account.': 'جارٍ إنشاء الحساب...',
  'Already have an account?': 'لديك حساب بالفعل؟',
  'Enter your email to receive a reset link.':
      'أدخل بريدك الإلكتروني لتلقي رابط إعادة التعيين.',
  'Sending.': 'جارٍ الإرسال...',
  'Ready for your next trip?': 'مستعد لرحلتك القادمة؟',
  'Manage your account and get ready to explore new destinations.':
      'أدر حسابك واستعد لاستكشاف وجهات جديدة.',
  'View my profile': 'عرض ملفي الشخصي',
  'Hello': 'مرحباً',
  'traveler': 'مسافر',
  'Sign in failed': 'فشل تسجيل الدخول',
  'Registration failed': 'فشل التسجيل',
  'Please retry.': 'حاول مجدداً.',
  'New TripMate notification': 'إشعار جديد من TripMate',
  'Enter a valid email address.': 'أدخل بريداً إلكترونياً صحيحاً.',
  'Email or password is incorrect.':
      'البريد الإلكتروني أو كلمة المرور غير صحيحين.',
  'Email already registered. Try signing in.':
      'البريد مسجل بالفعل. حاول تسجيل الدخول.',
  'Choose a stronger password.': 'اختر كلمة مرور أقوى.',
  'No internet connection. Please retry.':
      'لا يوجد اتصال بالإنترنت. حاول مجدداً.',
  'Too many attempts. Try again later.': 'محاولات كثيرة. حاول لاحقاً.',
  'This account is disabled.': 'هذا الحساب معطل.',
  'Could not complete the request. Check your connection and try again.':
      'تعذر تنفيذ الطلب. تحقق من الاتصال وحاول مجدداً.',
};
