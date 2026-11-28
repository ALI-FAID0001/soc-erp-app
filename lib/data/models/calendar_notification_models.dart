enum CalendarDayType { shift, leave, tDay, holiday, normal }

CalendarDayType calendarDayTypeFromString(String value) {
  switch (value) {
    case "shift":
      return CalendarDayType.shift;
    case "leave":
      return CalendarDayType.leave;
    case "tDay":
      return CalendarDayType.tDay;
    case "holiday":
      return CalendarDayType.holiday;
    default:
      return CalendarDayType.normal;
  }
}

class CalendarDayModel {
  final DateTime gregorianDate;
  final String hijriDate;
  final CalendarDayType dayType;

  CalendarDayModel({required this.gregorianDate, required this.hijriDate, required this.dayType});

  factory CalendarDayModel.fromJson(Map<String, dynamic> json) => CalendarDayModel(
        gregorianDate: DateTime.parse(json["gregorian_date"] as String),
        hijriDate: json["hijri_date"] as String,
        dayType: calendarDayTypeFromString(json["day_type"] as String),
      );
}

class NotificationModel {
  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;
  final String category;
  final DateTime createdAt;

  NotificationModel({
    required this.titleAr,
    required this.titleEn,
    required this.bodyAr,
    required this.bodyEn,
    required this.category,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) => NotificationModel(
        titleAr: json["title_ar"] as String,
        titleEn: json["title_en"] as String,
        bodyAr: json["body_ar"] as String,
        bodyEn: json["body_en"] as String,
        category: json["category"] as String,
        createdAt: DateTime.parse(json["created_at"] as String),
      );
}
