// ==========================================================
//                    Models
// ==========================================================

class Lesson {
  final String id;
  final String bookName;
  final LessonGroup group;
  final String grade;
  final int coefficient;
  final List<Unit> units;

  const Lesson({
    required this.id,
    required this.bookName,
    required this.group,
    required this.grade,
    required this.coefficient,
    required this.units,
  });
}

class Unit {
  final String id;
  final String name;
  final UnitPriority priority;

  const Unit({
    required this.id,
    required this.name,
    this.priority = UnitPriority.normal,
  });
}

enum LessonGroup {
  technical,
  basic,
  general,
  nonTechnical,
}

enum UnitPriority {
  first,
  normal,
  last,
}

extension LessonGroupX on LessonGroup {
  String get label {
    switch (this) {
      case LessonGroup.technical:
        return 'تخصصی';
      case LessonGroup.basic:
        return 'پایه';
      case LessonGroup.general:
        return 'عمومی';
      case LessonGroup.nonTechnical:
        return 'غیرفنی';
    }
  }
}

// ==========================================================
//              دروس مشترک (پایه + عمومی + غیرفنی مشترک)
// ==========================================================
const commonLessons = <Lesson>[
  // ============ عمومی ============
  Lesson(
    id: 'persian_12',
    bookName: 'فارسی',
    group: LessonGroup.general,
    grade: 'دوازدهم',
    coefficient: 3,
    units: [
      Unit(id: 'pe_1', name: 'آرایه‌ها'),
      Unit(id: 'pe_2', name: 'کلمات مهم املایی'),
      Unit(id: 'pe_3', name: 'وابسته‌های وابسته'),
      Unit(id: 'pe_4', name: 'قرابت معنایی'),
      Unit(id: 'pe_5', name: 'نگارش'),
      Unit(id: 'pe_6', name: 'معنی کلمات'),
      Unit(id: 'pe_7', name: 'تاریخ ادبیات'),
    ],
  ),
  Lesson(
    id: 'arabic_12',
    bookName: 'عربی',
    group: LessonGroup.general,
    grade: 'دوازدهم',
    coefficient: 3,
    units: [
      Unit(id: 'ar_1', name: 'درس اول'),
      Unit(id: 'ar_2', name: 'درس دوم'),
      Unit(id: 'ar_3', name: 'درس سوم'),
      Unit(id: 'ar_4', name: 'درس چهارم'),
    ],
  ),
  Lesson(
    id: 'religion_12',
    bookName: 'دین و زندگی',
    group: LessonGroup.general,
    grade: 'دوازدهم',
    coefficient: 3,
    units: [
      Unit(id: 're_1', name: 'هستی بخش'),
      Unit(id: 're_2', name: 'یگانه بی‌همتا'),
      Unit(id: 're_3', name: 'توحید و سبک زندگی'),
      Unit(id: 're_4', name: 'فقط برای او'),
      Unit(id: 're_5', name: 'قدرت پرواز'),
      Unit(id: 're_6', name: 'سنت‌های خداوند در زندگی'),
      Unit(id: 're_7', name: 'بازگشت'),
      Unit(id: 're_8', name: 'زندگی در دنیای امروز و عمل به احکام الهی'),
      Unit(id: 're_9', name: 'پایه‌های استوار'),
      Unit(id: 're_10', name: 'تمدن جدید و مسئولیت ما'),
    ],
  ),
  Lesson(
    id: 'english_10',
    bookName: 'زبان انگلیسی (۱)',
    group: LessonGroup.general,
    grade: 'دهم',
    coefficient: 3,
    units: [
      Unit(id: 'en10_1', name: 'Saving Nature'),
      Unit(id: 'en10_2', name: 'Wonder of Creation'),
    ],
  ),
  Lesson(
    id: 'english_11',
    bookName: 'زبان انگلیسی (۲)',
    group: LessonGroup.general,
    grade: 'یازدهم',
    coefficient: 3,
    units: [
      Unit(id: 'en11_1', name: 'The Value of Knowledge'),
      Unit(id: 'en11_2', name: 'Traveling the World'),
    ],
  ),

  // ============ پایه ============
  Lesson(
    id: 'math_1',
    bookName: 'ریاضی (۱)',
    group: LessonGroup.basic,
    grade: 'دهم',
    coefficient: 6,
    units: [
      Unit(id: 'm1_1', name: 'نسبت و تناسب'),
      Unit(id: 'm1_2', name: 'درصد و کاربردهای آن'),
      Unit(id: 'm1_3', name: 'معادله‌های درجه دوم'),
      Unit(id: 'm1_4', name: 'توان‌رسانی به توان اعداد گویا'),
      Unit(id: 'm1_5', name: 'نسبت‌های مثلثاتی'),
    ],
  ),
  Lesson(
    id: 'math_2',
    bookName: 'ریاضی (۲)',
    group: LessonGroup.basic,
    grade: 'یازدهم',
    coefficient: 6,
    units: [
      Unit(id: 'm2_1', name: 'تابع'),
      Unit(id: 'm2_2', name: 'تابع‌های خطی و درجه دوم'),
      Unit(id: 'm2_3', name: 'زاویه‌های دلخواه و نسبت‌های مثلثاتی'),
      Unit(id: 'm2_4', name: 'لگاریتم و خواص آن'),
      Unit(id: 'm2_5', name: 'آمار توصیفی'),
    ],
  ),
  Lesson(
    id: 'math_3',
    bookName: 'ریاضی (۳)',
    group: LessonGroup.basic,
    grade: 'دوازدهم',
    coefficient: 6,
    units: [
      Unit(id: 'm3_1', name: 'کاربرد برخی تابع‌ها در زندگی'),
      Unit(id: 'm3_2', name: 'درک مفهوم حد'),
      Unit(id: 'm3_3', name: 'مقایسه حدهای یک‌طرفه و دوطرفه'),
      Unit(id: 'm3_4', name: 'درک مفهوم مشتق'),
      Unit(id: 'm3_5', name: 'محاسبه و کاربرد مشتق'),
    ],
  ),
  Lesson(
    id: 'physics',
    bookName: 'فیزیک',
    group: LessonGroup.basic,
    grade: 'دهم',
    coefficient: 6,
    units: [
      Unit(id: 'ph_1', name: 'فیزیک و اندازه‌گیری'),
      Unit(id: 'ph_2', name: 'مکانیک'),
      Unit(id: 'ph_3', name: 'حالت‌های ماده و فشار'),
      Unit(id: 'ph_4', name: 'دما و گرما'),
      Unit(id: 'ph_5', name: 'جریان و مدار الکتریکی'),
    ],
  ),
  Lesson(
    id: 'chemistry',
    bookName: 'شیمی',
    group: LessonGroup.basic,
    grade: 'یازدهم',
    coefficient: 6,
    units: [
      Unit(id: 'ch_1', name: 'ساختار اتم و مفاهیم پایه شیمی'),
      Unit(id: 'ch_2', name: 'فرایندهای شیمیایی'),
      Unit(id: 'ch_3', name: 'محلول و کلوئید'),
      Unit(id: 'ch_4', name: 'الکتروشیمی'),
      Unit(id: 'ch_5', name: 'ترکیب‌های کربن‌دار'),
    ],
  ),

  // ============ غیرفنی مشترک ============
  Lesson(
    id: 'work_environment',
    bookName: 'الزامات محیط کار',
    group: LessonGroup.nonTechnical,
    grade: 'دهم',
    coefficient: 3,
    units: [
      Unit(id: 'we_1', name: 'پودمان ۱'),
      Unit(id: 'we_2', name: 'پودمان ۲'),
      Unit(id: 'we_3', name: 'پودمان ۳'),
      Unit(id: 'we_4', name: 'پودمان ۴'),
      Unit(id: 'we_5', name: 'پودمان ۵'),
    ],
  ),
  Lesson(
    id: 'innovation',
    bookName: 'کارگاه نوآوری و کارآفرینی',
    group: LessonGroup.nonTechnical,
    grade: 'یازدهم',
    coefficient: 3,
    units: [
      Unit(id: 'in_1', name: 'پودمان ۱'),
      Unit(id: 'in_2', name: 'پودمان ۲'),
      Unit(id: 'in_3', name: 'پودمان ۳'),
      Unit(id: 'in_4', name: 'پودمان ۴'),
      Unit(id: 'in_5', name: 'پودمان ۵'),
    ],
  ),
  Lesson(
    id: 'professional_ethics',
    bookName: 'اخلاق حرفه‌ای',
    group: LessonGroup.nonTechnical,
    grade: 'دوازدهم',
    coefficient: 3,
    units: [
      Unit(id: 'eth_1', name: 'پودمان ۱'),
      Unit(id: 'eth_2', name: 'پودمان ۲'),
      Unit(id: 'eth_3', name: 'پودمان ۳'),
      Unit(id: 'eth_4', name: 'پودمان ۴'),
      Unit(id: 'eth_5', name: 'پودمان ۵'),
    ],
  ),
];

// ==========================================================
//              شبکه و نرم‌افزار - تخصصی (406)
// ==========================================================
const _networkTechnicalLessons = <Lesson>[
  // ============ تخصصی دهم ============
  Lesson(
    id: 'tech_knowledge',
    bookName: 'دانش فنی پایه',
    group: LessonGroup.technical,
    grade: 'دهم',
    coefficient: 12,
    units: [
      Unit(id: 'tk_1', name: 'کلیات'),
      Unit(id: 'tk_2', name: 'الگوریتم و فلوچارت'),
      Unit(id: 'tk_3', name: 'تبدیل مبناها'),
      Unit(id: 'tk_4', name: 'تجزیه و تحلیل سیستم‌های اطلاعاتی'),
      Unit(id: 'tk_5', name: 'فناوری‌های نوین'),
    ],
  ),
  Lesson(
    id: 'computer_setup',
    bookName: 'نصب و راه‌اندازی سیستم‌های رایانه',
    group: LessonGroup.technical,
    grade: 'دهم',
    coefficient: 12,
    units: [
      Unit(id: 'cs_1', name: 'راه‌اندازی و کاربری رایانه'),
      Unit(id: 'cs_2', name: 'کاربری سیستم‌عامل'),
      Unit(id: 'cs_3', name: 'کار با نرم‌افزارهای اداری'),
      Unit(id: 'cs_4', name: 'مونتاژ رایانه'),
      Unit(id: 'cs_5', name: 'نصب و نگهداری سیستم‌عامل'),
    ],
  ),
  Lesson(
    id: 'content_creation',
    bookName: 'تولید محتوای الکترونیک و برنامه‌سازی',
    group: LessonGroup.technical,
    grade: 'دهم',
    coefficient: 12,
    units: [
      Unit(id: 'cc_1', name: 'طراحی گرافیکی'),
      Unit(id: 'cc_2', name: 'طراحی محتوای الکترونیک'),
      Unit(id: 'cc_3', name: 'تولید چندرسانه‌ای'),
      Unit(id: 'cc_4', name: 'حل مسائل ساده'),
      Unit(id: 'cc_5', name: 'حل مسائل شرطی'),
    ],
  ),

  // ============ تخصصی یازدهم ============
  Lesson(
    id: 'database_dev',
    bookName: 'توسعه برنامه‌سازی و پایگاه داده',
    group: LessonGroup.technical,
    grade: 'یازدهم',
    coefficient: 12,
    units: [
      Unit(id: 'dd_1', name: 'پیاده‌سازی پایگاه داده'),
      Unit(id: 'dd_2', name: 'مدیریت مجموعه داده'),
      Unit(id: 'dd_3', name: 'طراحی واسط گرافیکی'),
      Unit(id: 'dd_4', name: 'توسعه واسط گرافیکی'),
      Unit(id: 'dd_5', name: 'مدیریت پایگاه داده'),
    ],
  ),
  Lesson(
    id: 'web_design',
    bookName: 'پیاده‌سازی سیستم‌های اطلاعاتی و طراحی وب',
    group: LessonGroup.technical,
    grade: 'یازدهم',
    coefficient: 12,
    units: [
      Unit(id: 'wd_1', name: 'نرم‌افزار صفحه گسترده'),
      Unit(id: 'wd_2', name: 'طراحی صفحات وب ایستا'),
      Unit(id: 'wd_3', name: 'طراحی صفحات وب پویا'),
      Unit(id: 'wd_4', name: 'پیاده‌سازی پایگاه داده در وب'),
      Unit(id: 'wd_5', name: 'مدیریت صفحات وب پویا'),
    ],
  ),

  // ============ تخصصی دوازدهم ============
  Lesson(
    id: 'tech_specialized',
    bookName: 'دانش فنی تخصصی',
    group: LessonGroup.technical,
    grade: 'دوازدهم',
    coefficient: 12,
    units: [
      Unit(id: 'ts_1', name: 'دسته‌بندی و انتخاب شبکه'),
      Unit(id: 'ts_2', name: 'تحلیل امنیت در فاوا'),
      Unit(id: 'ts_3', name: 'کسب اطلاعات فنی'),
      Unit(id: 'ts_4', name: 'تحلیل و کاربست شبکه‌های مجازی'),
      Unit(id: 'ts_5', name: 'کاربرد هوش مصنوعی'),
    ],
  ),
  Lesson(
    id: 'network_maintenance',
    bookName: 'نصب و نگهداری تجهیزات شبکه و سخت‌افزار',
    group: LessonGroup.technical,
    grade: 'دوازدهم',
    coefficient: 12,
    units: [
      Unit(id: 'nm_1', name: 'نصب تجهیزات شبکه'),
      Unit(id: 'nm_2', name: 'راه‌اندازی شبکه'),
      Unit(id: 'nm_3', name: 'پیکربندی شبکه بی‌سیم و مودم'),
      Unit(id: 'nm_4', name: 'مدیریت متمرکز شبکه'),
      Unit(id: 'nm_5', name: 'عیب‌یابی شبکه'),
    ],
  ),
  Lesson(
    id: 'ecommerce_security',
    bookName: 'تجارت الکترونیک و امنیت شبکه',
    group: LessonGroup.technical,
    grade: 'دوازدهم',
    coefficient: 12,
    units: [
      Unit(id: 'es_1', name: 'ایجاد کار و کسب الکترونیکی'),
      Unit(id: 'es_2', name: 'توسعه کار و کسب الکترونیکی'),
      Unit(id: 'es_3', name: 'راه‌اندازی مسیریاب'),
      Unit(id: 'es_4', name: 'تنظیمات امنیت شبکه'),
      Unit(id: 'es_5', name: 'نصب و راه‌اندازی شبکه‌افزارها'),
    ],
  ),
];

// ==========================================================
//  🆕 شبکه و نرم‌افزار 407 — تخصصی (دهم + یازدهم)
// ==========================================================
const _networkTechnicalLessons_407 = <Lesson>[
  // ============ دهم 407 ============
  Lesson(
    id: 'tech_knowledge_407',
    bookName: 'دانش فنی پایه',
    group: LessonGroup.technical,
    grade: 'دهم',
    coefficient: 12,
    units: [
      Unit(id: 'tk407_1', name: 'مفاهیم پایه سخت‌افزار و نرم‌افزار'),
      Unit(id: 'tk407_2', name: 'اینترنت و رایانش ابری'),
      Unit(id: 'tk407_3', name: 'حل مسئله و الگوریتم و فلوچارت'),
      Unit(id: 'tk407_4', name: 'هوش مصنوعی و کاربردهای آن'),
      Unit(id: 'tk407_5', name: 'امنیت داده و اطلاعات'),
    ],
  ),
  Lesson(
    id: 'computer_maintenance_407',
    bookName: 'نگهداری سیستم‌های رایانه‌ای',
    group: LessonGroup.technical,
    grade: 'دهم',
    coefficient: 12,
    units: [
      Unit(id: 'cm407_1', name: 'نصب سیستم‌عامل ویندوز ۱۱'),
      Unit(id: 'cm407_2', name: 'نصب سیستم‌عامل لینوکس'),
      Unit(id: 'cm407_3', name: 'نصب سیستم‌عامل اندروید'),
      Unit(id: 'cm407_4', name: 'نصب و پیکربندی سیستم‌عامل macOS'),
      Unit(id: 'cm407_5', name: 'ارزیابی فنی سخت‌افزار'),
    ],
  ),
  Lesson(
    id: 'computer_services_407',
    bookName: 'ارائه‌دهنده خدمات رایانه‌ای',
    group: LessonGroup.technical,
    grade: 'دهم',
    coefficient: 12,
    units: [
      Unit(id: 'cs407_1', name: 'تایپ و صفحه‌آرایی متن سفارشی'),
      Unit(id: 'cs407_2', name: 'ساخت بانک داده در صفحه گسترده'),
      Unit(id: 'cs407_3', name: 'طراحی ساختار و تهیه اسلاید ارائه محتوا'),
      Unit(id: 'cs407_4', name: 'طراحی بانک‌های اطلاعاتی'),
      Unit(id: 'cs407_5', name: 'مستندسازی'),
    ],
  ),

  // ============ یازدهم 407 ============
  Lesson(
    id: 'content_production_407',
    bookName: 'تولید محتوای رایانه‌ای',
    group: LessonGroup.technical,
    grade: 'یازدهم',
    coefficient: 12,
    units: [
      Unit(id: 'cp407_1', name: 'طراح گرافیک رایانه‌ای پیکسلی'),
      Unit(id: 'cp407_2', name: 'طراح گرافیک رایانه‌ای برداری'),
      Unit(id: 'cp407_3', name: 'ضبط و تدوین محتوای ویدئویی'),
      Unit(id: 'cp407_4', name: 'ضبط و تدوین محتوای صوتی'),
      Unit(id: 'cp407_5', name: 'تولید و توسعه پویانمایی'),
    ],
  ),
  Lesson(
    id: 'web_design_407',
    bookName: 'طراحی سایت',
    group: LessonGroup.technical,
    grade: 'یازدهم',
    coefficient: 12,
    units: [
      Unit(id: 'wd407_1', name: 'برنامه‌نویسی پایتون'),
      Unit(id: 'wd407_2', name: 'طراحی صفحات وب ایستا'),
      Unit(id: 'wd407_3', name: 'تولید صفحات وب تعاملی'),
      Unit(id: 'wd407_4', name: 'توسعه وب پایتون'),
      Unit(id: 'wd407_5', name: 'برنامه‌نویسی جنگو'),
    ],
  ),
];

// ==========================================================
//              شبکه و نرم‌افزار - غیرفنی اختصاصی
// ==========================================================
const _networkNonTechnical = <Lesson>[
  Lesson(
    id: 'new_tech',
    bookName: 'کاربرد فناوری‌های نوین',
    group: LessonGroup.nonTechnical,
    grade: 'دوازدهم',
    coefficient: 3,
    units: [
      Unit(id: 'nt_1', name: 'پودمان ۱'),
      Unit(id: 'nt_2', name: 'پودمان ۲'),
      Unit(id: 'nt_3', name: 'پودمان ۳'),
      Unit(id: 'nt_4', name: 'پودمان ۴'),
      Unit(id: 'nt_5', name: 'پودمان ۵'),
    ],
  ),
];

// ==========================================================
//              حسابداری - تخصصی (406)
// ==========================================================
const _accountingTechnicalLessons = <Lesson>[
  // ============ تخصصی دهم ============
  Lesson(
    id: 'acc_cash',
    bookName: 'حسابداری وجوه نقد و تحریر دفاتر قانونی',
    group: LessonGroup.technical,
    grade: 'دهم',
    coefficient: 12,
    units: [
      Unit(id: 'acch_1', name: 'حسابداری پرداخت‌ها'),
      Unit(id: 'acch_2', name: 'حسابداری دریافت‌ها'),
      Unit(id: 'acch_3', name: 'تحریر دفاتر قانونی'),
      Unit(id: 'acch_4', name: 'امور مرتبط با تنخواه گردان'),
      Unit(id: 'acch_5', name: 'تهیه و تنظیم صورت مغایرت بانکی'),
    ],
  ),
  Lesson(
    id: 'acc_buy_sell',
    bookName: 'حسابداری خرید و فروش',
    group: LessonGroup.technical,
    grade: 'دهم',
    coefficient: 12,
    units: [
      Unit(id: 'acbs_1', name: 'حسابداری خرید کالا'),
      Unit(id: 'acbs_2', name: 'حسابداری فروش کالا'),
      Unit(id: 'acbs_3', name: 'حسابداری تنظیم کارت حساب کالا'),
      Unit(id: 'acbs_4', name: 'حسابداری تعدیلات خرید کالا'),
      Unit(id: 'acbs_5', name: 'حسابداری تعدیلات فروش کالا'),
    ],
  ),
  Lesson(
    id: 'acc_knowledge',
    bookName: 'دانش فنی پایه',
    group: LessonGroup.technical,
    grade: 'دهم',
    coefficient: 12,
    units: [
      Unit(id: 'ack_1', name: 'کلیات'),
      Unit(id: 'ack_2', name: 'اصول و مبانی'),
      Unit(id: 'ack_3', name: 'تجهیزات و کاربرد آن'),
      Unit(id: 'ack_4', name: 'محاسبات و برآوردها'),
      Unit(id: 'ack_5', name: 'مستندسازی و گزارش‌نویسی'),
    ],
  ),

  // ============ تخصصی یازدهم ============
  Lesson(
    id: 'acc_assets',
    bookName: 'حسابداری اموال و انبار',
    group: LessonGroup.technical,
    grade: 'یازدهم',
    coefficient: 12,
    units: [
      Unit(id: 'acas_1', name: 'صدور سند حسابداری خرید بیمه و اموال'),
      Unit(id: 'acas_2', name: 'صدور سند استهلاک اموال'),
      Unit(id: 'acas_3', name: 'صدور اسناد کنارگذاری و فروش دارایی ثابت'),
      Unit(id: 'acas_4', name: 'ثبت هزینه‌های خدمات پس از فروش'),
      Unit(id: 'acas_5', name: 'صدور تعدیلات موجودی کالا'),
    ],
  ),
  Lesson(
    id: 'acc_salary',
    bookName: 'حسابداری حقوق و دستمزد',
    group: LessonGroup.technical,
    grade: 'یازدهم',
    coefficient: 12,
    units: [
      Unit(id: 'acsal_1', name: 'کنترل ساعت کارکرد پرسنل'),
      Unit(id: 'acsal_2', name: 'محاسبه حقوق و دستمزد'),
      Unit(id: 'acsal_3', name: 'تهیه جداول بیمه و مالیات حقوق'),
      Unit(id: 'acsal_4', name: 'حسابداری سند حقوق و دستمزد'),
      Unit(id: 'acsal_5', name: 'مزایای پایان خدمت و تسویه'),
    ],
  ),

  // ============ تخصصی دوازدهم ============
  Lesson(
    id: 'acc_cost',
    bookName: 'حسابداری بهای تمام‌شده و مالیاتی',
    group: LessonGroup.technical,
    grade: 'دوازدهم',
    coefficient: 12,
    units: [
      Unit(id: 'accost_1', name: 'خرید و مصرف مواد'),
      Unit(id: 'accost_2', name: 'حقوق و دستمزد'),
      Unit(id: 'accost_3', name: 'سربار ساخت'),
      Unit(id: 'accost_4', name: 'مالیات بر ارزش افزوده'),
      Unit(id: 'accost_5', name: 'مالیات تکلیفی'),
    ],
  ),
  Lesson(
    id: 'acc_financial',
    bookName: 'حسابداری تهیه و تنظیم صورت‌های مالی',
    group: LessonGroup.technical,
    grade: 'دوازدهم',
    coefficient: 12,
    units: [
      Unit(id: 'acfin_1', name: 'تهیه تراز آزمایشی'),
      Unit(id: 'acfin_2', name: 'تهیه و تنظیم صورت سود و زیان'),
      Unit(id: 'acfin_3', name: 'تهیه و تنظیم ترازنامه'),
      Unit(id: 'acfin_4', name: 'بستن حساب‌های مالی'),
      Unit(id: 'acfin_5', name: 'مالیات بر عملکرد'),
    ],
  ),
  Lesson(
    id: 'acc_specialized',
    bookName: 'دانش فنی تخصصی',
    group: LessonGroup.technical,
    grade: 'دوازدهم',
    coefficient: 12,
    units: [
      Unit(id: 'acsp_1', name: 'ارائه صورت معاملات فصلی'),
      Unit(id: 'acsp_2', name: 'اعتبارات اسنادی'),
      Unit(id: 'acsp_3', name: 'حسابداری سرمایه‌گذاری‌ها'),
      Unit(id: 'acsp_4', name: 'صورت‌های مالی'),
      Unit(id: 'acsp_5', name: 'کسب اطلاعات فنی'),
    ],
  ),
];

// ==========================================================
//              حسابداری - غیرفنی اختصاصی
// ==========================================================
const _accountingNonTechnical = <Lesson>[
  Lesson(
    id: 'production_management',
    bookName: 'مدیریت تولید',
    group: LessonGroup.nonTechnical,
    grade: 'یازدهم',
    coefficient: 3,
    units: [
      Unit(id: 'pm_1', name: 'پودمان ۱'),
      Unit(id: 'pm_2', name: 'پودمان ۲'),
      Unit(id: 'pm_3', name: 'پودمان ۳'),
      Unit(id: 'pm_4', name: 'پودمان ۴'),
      Unit(id: 'pm_5', name: 'پودمان ۵'),
    ],
  ),
];

// ==========================================================
//              ترکیب نهایی (406 — دست‌نخورده)
// ==========================================================
final networkLessons = <Lesson>[
  ..._networkTechnicalLessons,
  ...commonLessons,
  ..._networkNonTechnical,
];

final accountingLessons = <Lesson>[
  ..._accountingTechnicalLessons,
  ...commonLessons,
  ..._accountingNonTechnical,
];

// ==========================================================
//  🆕 ترکیب نهایی 407 (فقط شبکه — چون حسابداری 407 نیومده)
// ==========================================================
final networkLessons_407 = <Lesson>[
  ..._networkTechnicalLessons_407,
  ...commonLessons,
  ..._networkNonTechnical,
];

// ==========================================================
//                    Helpers
// ==========================================================

/// ⚡ تابع اصلی (بدون تغییر — سازگار با کد قبلی)
List<Lesson> getLessonsForField(String field) {
  if (field == 'شبکه و نرم‌افزار') {
    return networkLessons;
  } else if (field == 'حسابداری') {
    return accountingLessons;
  }
  return [];
}

/// 🆕 تابع جدید برای 407 (بدون دست زدن به تابع قبلی)
List<Lesson> getLessonsForField407(String field) {
  if (field == 'شبکه و نرم‌افزار') {
    return networkLessons_407;
  } else if (field == 'حسابداری') {
    // 🟡 موقت: حسابداری 407 هنوز نیومده، همون 406 برمی‌گرده
    return accountingLessons;
  }
  return [];
}

List<Lesson> filterByGroup(List<Lesson> lessons, LessonGroup group) {
  return lessons.where((l) => l.group == group).toList();
}

List<Lesson> filterByGrade(List<Lesson> lessons, String grade) {
  return lessons.where((l) => l.grade == grade).toList();
}