//! Shared fixture contract router. One arm per contract family; domain logic
//! stays in `features` and authentication parsers stay in `auth`.
use chrono::{DateTime, NaiveDate};
use ginkgo_upstream::{
    auth::cas,
    codecs::{bykc, checkin, classroom, grades, homework, library, schedule, today},
    foundation::school_time,
    AppError, ErrorCode,
};
use serde::{de::DeserializeOwned, Deserialize};
use serde_json::{json, Value};

fn decode<T: DeserializeOwned>(value: Value) -> Result<T, AppError> {
    serde_json::from_value(value).map_err(|_| AppError::changed())
}

pub fn execute_contract(contract: &str, version: u32, input: Value) -> Result<Value, AppError> {
    if version != 1 {
        return Err(AppError::new(ErrorCode::UnsupportedContract));
    }
    let value = match contract {
        "campus_card.balance" => {
            let card_number =
                ginkgo_upstream::codecs::campus_card::campus_card_number(&input["cards"])?;
            if card_number.is_empty() {
                return Err(AppError::changed());
            }
            json!({"balanceMinor": ginkgo_upstream::codecs::campus_card::balance_minor(&input["balance"])?})
        }
        "homework.course_context" => {
            let mut page = homework::parse_page(input["page"].clone())?;
            homework::apply_course_context(&mut page.items, &input["courses"])?;
            serde_json::to_value(page).map_err(|_| AppError::changed())?
        }
        "updates.android" => serde_json::to_value(ginkgo_upstream::codecs::updates::parse(
            &input["releases"].to_string(),
            input["current"].as_str().ok_or_else(AppError::invalid)?,
        )?)
        .map_err(|_| AppError::changed())?,
        "classroom.filter" => {
            let result = classroom::filter(decode(input)?)?;
            let ids: std::collections::BTreeMap<_, _> = result
                .buildings
                .into_iter()
                .map(|(building, rooms)| {
                    (
                        building,
                        rooms.into_iter().map(|r| r.room.id).collect::<Vec<_>>(),
                    )
                })
                .collect();
            json!({"roomIDsByBuilding": ids, "summary": result.summary})
        }
        "classroom.parse_response" => {
            let rooms = classroom::parse_upstream_response(input)?;
            json!({"roomIDsByBuilding": classroom::room_ids_by_building(&rooms)})
        }
        "school_time.beijing_day" => {
            let request: school_time::DayRequest = decode(input)?;
            serde_json::to_value(school_time::beijing_day(&request.instant)?)
                .map_err(|_| AppError::changed())?
        }
        "schedule.snapshot_retained_weeks" => {
            let request: schedule::MergeRequest = decode(input)?;
            let probe_week = request.previous.as_ref().map(|s| s.week_number);
            let snapshot = schedule::retain_weeks(request)?;
            let weeks = snapshot
                .term_courses
                .as_ref()
                .ok_or_else(AppError::changed)?;
            let ids: std::collections::BTreeMap<_, _> = weeks
                .iter()
                .map(|(week, courses)| {
                    (
                        week.clone(),
                        courses.iter().map(|c| &c.id).collect::<Vec<_>>(),
                    )
                })
                .collect();
            let selectable = probe_week
                .and_then(|week| snapshot.select_week(week))
                .map(|s| s.week_number);
            json!({"courseIDsByWeek": ids, "selectableCachedWeek": selectable})
        }
        "tasks.document" => serde_json::to_value(ginkgo_domain::features::tasks::parse(input)?)
            .map_err(|_| AppError::changed())?,
        "notices.list" => serde_json::to_value(ginkgo_upstream::codecs::notices::parse(
            input["html"].as_str().ok_or_else(AppError::changed)?,
        )?)
        .map_err(|_| AppError::changed())?,
        "cgyy.venues" => serde_json::to_value(ginkgo_upstream::codecs::cgyy::sites(&input)?)
            .map_err(|_| AppError::changed())?,
        // The shared v1 contract predates live approval/cancellation metadata.
        // Keep its exact named projection, while live APIs retain the richer Order.
        "cgyy.orders" => Value::Array(
            ginkgo_upstream::codecs::cgyy::orders(&input)?
                .into_iter()
                .map(|order| {
                    json!({"id": order.id, "place": order.place, "date": order.date,
                "time": order.time, "status": order.status})
                })
                .collect(),
        ),
        "cgyy.day" => serde_json::to_value(ginkgo_upstream::codecs::cgyy::day(
            &input["response"],
            input["site_id"].as_i64().ok_or_else(AppError::invalid)?,
            input["date"].as_str().ok_or_else(AppError::invalid)?,
        )?)
        .map_err(|_| AppError::changed())?,
        "cgyy.order" => serde_json::to_value(ginkgo_upstream::codecs::cgyy::order(&input)?)
            .map_err(|_| AppError::changed())?,
        "cgyy.lockCode" => serde_json::to_value(ginkgo_upstream::codecs::cgyy::lock_code(&input)?)
            .map_err(|_| AppError::changed())?,
        "graduate.execution" => {
            json!({"sections":ginkgo_upstream::codecs::graduate::parse_execution(&input)?})
        }
        "bykc.envelope" => ginkgo_upstream::adapters::bykc_http::decode_envelope(&input)?,
        "bykc.catalog" => serde_json::to_value(bykc::parse_catalog(
            &input["config"],
            input["pages"].as_array().ok_or_else(AppError::changed)?,
        )?)
        .map_err(|_| AppError::changed())?,
        "bykc.chosen" => {
            serde_json::to_value(bykc::parse_chosen(&input)?).map_err(|_| AppError::changed())?
        }
        "bykc.statistics" => serde_json::to_value(bykc::parse_statistics(&input)?)
            .map_err(|_| AppError::changed())?,
        "bykc.semester" => {
            let terms = bykc::parse_catalog(&input["config"], &[])?.terms;
            let term = bykc::current_semester(
                &terms,
                input["instant"].as_str().ok_or_else(AppError::invalid)?,
            )?;
            serde_json::json!({"range": term.as_ref().and_then(bykc::semester_range), "term": term})
        }
        "bykc.course_filter" => {
            serde_json::to_value(bykc::filter(decode(input)?)?).map_err(|_| AppError::changed())?
        }
        "auth.cas_login_page" => {
            #[derive(Deserialize)]
            struct LoginPageInput {
                html: String,
            }
            let input: LoginPageInput = decode(input)?;
            let captcha = cas::detect_captcha(&input.html).map(|challenge| {
                json!({
                    "type": challenge.captcha_type,
                    "id": challenge.id,
                    "imageURL": challenge.image_url,
                })
            });
            json!({
                "execution": cas::extract_execution(&input.html),
                "formAction": cas::extract_login_form_action(&input.html),
                "captcha": captcha,
            })
        }
        "auth.uc_status" => {
            #[derive(Deserialize)]
            struct UcStatusInput {
                body: String,
            }
            let input: UcStatusInput = decode(input)?;
            match ginkgo_upstream::auth::uc::parse_uc_status(&input.body) {
                Ok(profile) => json!({
                    "valid": true,
                    "schoolID": profile.school_id,
                    "name": profile.name,
                }),
                Err(error) if error.code == ErrorCode::ChangedResponse => {
                    json!({"error": error.code})
                }
                Err(_) => json!({"valid": false}),
            }
        }
        "schedule.graduate_terms" => {
            #[derive(Deserialize)]
            struct BodyInput {
                body: Value,
            }
            let input: BodyInput = decode(input)?;
            json!({"terms": schedule::parse_graduate_terms(input.body)?})
        }
        "schedule.graduate_schedule" => {
            #[derive(Deserialize)]
            struct GraduateInput {
                body: Value,
                term: String,
                today: String,
                week: i32,
            }
            let input: GraduateInput = decode(input)?;
            let today = NaiveDate::parse_from_str(&input.today, "%Y-%m-%d")
                .map_err(|_| AppError::invalid())?;
            let weeks = schedule::parse_graduate_weeks_at(input.body.clone(), &input.term, today)?;
            let courses = schedule::parse_graduate_courses(input.body, &input.term, input.week)?;
            json!({
                "weeks": weeks.len(),
                "currentWeek": weeks.iter().find(|week| week.current).map(|week| week.number),
                "weekCourses": courses.into_iter().map(|course| course.name).collect::<Vec<_>>(),
            })
        }
        "schedule.terms"
        | "schedule.weeks"
        | "schedule.undergraduate_courses"
        | "schedule.exams" => {
            #[derive(Deserialize)]
            struct BodyInput {
                body: Value,
            }
            let input: BodyInput = decode(input)?;
            match contract {
                "schedule.terms" => json!({"terms": schedule::parse_terms(input.body)?}),
                "schedule.weeks" => json!({"weeks": schedule::parse_weeks(input.body)?}),
                "schedule.undergraduate_courses" => json!({
                    "courses": schedule::parse_undergraduate_courses(input.body)?
                }),
                _ => json!({"exams": schedule::parse_exams(input.body)?}),
            }
        }
        "grades.buaa_score" => {
            #[derive(Deserialize)]
            struct BodyInput {
                body: Value,
            }
            let input: BodyInput = decode(input)?;
            json!({"courses": grades::parse_courses(input.body)?})
        }
        // Shared rule tables. The domain rules are the authority; the Dart
        // consumer asserts the same table, so neither language can drift away
        // from the other without a failing test.
        "rules.homework_deadline" => {
            #[derive(Deserialize)]
            struct DeadlineCase {
                #[serde(rename = "dueAt")]
                due_at: Option<String>,
                now: String,
            }
            #[derive(Deserialize)]
            struct DeadlineInput {
                cases: Vec<DeadlineCase>,
            }
            let input: DeadlineInput = decode(input)?;
            let mut results = Vec::with_capacity(input.cases.len());
            for case in input.cases {
                let now = DateTime::parse_from_rfc3339(&case.now)
                    .map_err(|_| AppError::invalid())?
                    .with_timezone(&chrono_tz::Asia::Shanghai);
                let status = ginkgo_domain::features::homework::classify_deadline(
                    case.due_at.as_deref(),
                    now,
                );
                results.push(json!({
                    "status": status,
                    "overdue": status
                        == ginkgo_domain::features::homework::HomeworkDeadlineStatus::Overdue,
                }));
            }
            json!({"results": results})
        }
        "rules.reminders" => {
            #[derive(Deserialize)]
            #[serde(rename_all = "camelCase")]
            struct CheckInCase {
                id: String,
                date: String,
                begins_at: String,
                ends_at: String,
                not_signed: bool,
                conflicting: bool,
                sign_in_allowed: Option<bool>,
                merged_record_count: usize,
            }
            #[derive(Deserialize)]
            #[serde(rename_all = "camelCase")]
            struct HomeworkCase {
                id: String,
                due_at: String,
                pending: bool,
            }
            #[derive(Deserialize)]
            #[serde(rename_all = "camelCase")]
            struct ReminderCase {
                checkin: Vec<CheckInCase>,
                homework: Vec<HomeworkCase>,
            }
            #[derive(Deserialize)]
            #[serde(rename_all = "camelCase")]
            struct ReminderInput {
                now_millis: i64,
                cases: Vec<ReminderCase>,
            }
            let input: ReminderInput = decode(input)?;
            let mut results = Vec::with_capacity(input.cases.len());
            for case in input.cases {
                let checkin = case
                    .checkin
                    .into_iter()
                    .map(
                        |v| ginkgo_domain::features::reminders::CheckInReminderInput {
                            id: v.id,
                            date: v.date,
                            begins_at: v.begins_at,
                            ends_at: v.ends_at,
                            not_signed: v.not_signed,
                            conflicting: v.conflicting,
                            sign_in_allowed: v.sign_in_allowed,
                            merged_record_count: v.merged_record_count,
                        },
                    )
                    .collect::<Vec<_>>();
                let homework = case
                    .homework
                    .into_iter()
                    .map(
                        |v| ginkgo_domain::features::reminders::HomeworkReminderInput {
                            id: v.id,
                            due_at: v.due_at,
                            pending: v.pending,
                        },
                    )
                    .collect::<Vec<_>>();
                let planned = ginkgo_domain::features::reminders::plan_checkin_homework_reminders(
                    &checkin,
                    &homework,
                    input.now_millis,
                );
                results.push(json!({
                    "plans": planned.plans.into_iter().map(|v| json!({
                        "key": v.key,
                        "group": v.group,
                        "atMillis": v.at_millis,
                        "expiresMillis": v.expires_millis,
                    })).collect::<Vec<_>>(),
                    "skipped": planned.skipped,
                }));
            }
            json!({"results": results})
        }
        "rules.library_mutation" => {
            #[derive(Deserialize)]
            struct MutationCase {
                value: Value,
            }
            #[derive(Deserialize)]
            struct MutationInput {
                cases: Vec<MutationCase>,
            }
            let input: MutationInput = decode(input)?;
            let mut results = Vec::with_capacity(input.cases.len());
            for case in input.cases {
                results.push(
                    serde_json::to_value(ginkgo_upstream::codecs::library_mutation::parse_result(
                        &case.value,
                    ))
                    .map_err(|_| AppError::changed())?,
                );
            }
            json!({"results": results})
        }
        "rules.checkin_window" => {
            #[derive(Deserialize)]
            struct WindowCase {
                date: String,
                #[serde(rename = "beginsAt")]
                begins_at: String,
                #[serde(rename = "endsAt")]
                ends_at: String,
                now: String,
            }
            #[derive(Deserialize)]
            struct WindowInput {
                cases: Vec<WindowCase>,
            }
            let input: WindowInput = decode(input)?;
            let mut results = Vec::with_capacity(input.cases.len());
            for case in input.cases {
                results.push(json!({
                    "open": ginkgo_domain::features::checkin::sign_in_window(
                        &case.date,
                        &case.begins_at,
                        &case.ends_at,
                        &case.now,
                    )
                }));
            }
            json!({"results": results})
        }
        "grades.term_parts" => {
            #[derive(Deserialize)]
            struct CodeInput {
                code: String,
            }
            let input: CodeInput = decode(input)?;
            let (year, semester) = grades::term_parts(&input.code)?;
            json!({"year": year, "semester": semester})
        }
        "schedule.today_courses" => {
            #[derive(Deserialize)]
            struct BodyInput {
                body: Value,
            }
            let input: BodyInput = decode(input)?;
            json!({"courses": today::parse_courses(input.body)?})
        }
        "library.login_user" => {
            #[derive(Deserialize)]
            struct BodyInput {
                body: Value,
            }
            let input: BodyInput = decode(input)?;
            let token = library::parse_login_user(&input.body)?;
            json!({"hasToken": !token.is_empty()})
        }
        "library.venues" | "library.areas" | "library.slots" | "library.seats"
        | "library.bookings" => {
            #[derive(Deserialize)]
            struct DataInput {
                data: Value,
            }
            let input: DataInput = decode(input)?;
            match contract {
                "library.venues" => json!({"venues": library::parse_venues(&input.data)?}),
                "library.areas" => json!({"areas": library::parse_areas(&input.data)?}),
                "library.slots" => json!({"slots": library::parse_slots(&input.data)?}),
                "library.seats" => json!({"seats": library::parse_seats(&input.data)?}),
                _ => json!({"bookings": library::parse_bookings(&input.data)?}),
            }
        }
        "library.public_stats" => {
            #[derive(Deserialize)]
            struct StatsInput {
                html: String,
                status: u16,
            }
            let input: StatsInput = decode(input)?;
            let response = ginkgo_upstream::foundation::http::HttpResponse::new(
                input.status,
                ginkgo_upstream::adapters::library_stats_http::URL,
                input.html,
            );
            serde_json::to_value(
                ginkgo_upstream::adapters::library_stats_http::parse_response(&response)?,
            )
            .map_err(|_| AppError::changed())?
        }
        "library.history" => {
            #[derive(Deserialize)]
            struct HistoryInput {
                #[serde(default)]
                data: Value,
                body: Option<Value>,
                page: i32,
                limit: i32,
            }
            let input: HistoryInput = decode(input)?;
            let data = match input.body {
                Some(body) => {
                    let response = ginkgo_upstream::foundation::http::HttpResponse::new(
                        200,
                        "https://booking.lib.buaa.edu.cn/v4/member/seat",
                        body.to_string(),
                    );
                    ginkgo_upstream::adapters::library_http::parse_envelope(&response)?
                        .get("data")
                        .cloned()
                        .unwrap_or(Value::Null)
                }
                None => input.data,
            };
            serde_json::to_value(library::parse_history(&data, input.page, input.limit)?)
                .map_err(|_| AppError::changed())?
        }
        "checkin.mutation" => {
            serde_json::to_value(checkin::parse_sign_in(&input)).map_err(|_| AppError::changed())?
        }
        "library.mutation" => serde_json::to_value(
            ginkgo_upstream::codecs::library_mutation::parse_result(&input),
        )
        .map_err(|_| AppError::changed())?,
        "checkin.app_login" => {
            let input: checkin::DayInput = decode(input)?;
            let session = checkin::parse_app_login(&input.body)?;
            json!({"userId": session.user_id, "hasSessionId": !session.session_id.is_empty()})
        }
        "checkin.course_schedule" => {
            let input: checkin::DayInput = decode(input)?;
            checkin::summary(&checkin::parse_course_schedule(&input.body)?)
        }
        "homework.spoc_detail" => {
            json!({"detail":homework::parse_detail(&input)?})
        }
        "homework.spoc_page" => {
            #[derive(Deserialize)]
            struct BodyInput {
                body: Value,
            }
            let input: BodyInput = decode(input)?;
            json!({"page": homework::parse_page(input.body)?})
        }
        "homework.spoc_encrypt" => {
            #[derive(Deserialize)]
            struct PlainInput {
                plain: String,
            }
            let input: PlainInput = decode(input)?;
            json!({"encoded": homework::encrypt_page_param(&input.plain)})
        }
        "cloud_print.jobs" => {
            let status = input["status"]
                .as_u64()
                .and_then(|v| u16::try_from(v).ok())
                .unwrap_or(200);
            let body = input["body"].to_string();
            let envelope = ginkgo_upstream::codecs::cloud_print::parse_envelope(status, &body)?;
            json!({"jobs": ginkgo_upstream::codecs::cloud_print::parse_jobs(&envelope)?})
        }
        "cloud_print.stations" => {
            let groups = ginkgo_upstream::codecs::cloud_print::parse_envelope(
                200,
                &input["groups"].to_string(),
            )?;
            let devices = ginkgo_upstream::codecs::cloud_print::parse_envelope(
                200,
                &input["devices"].to_string(),
            )?;
            json!({"stations": ginkgo_upstream::codecs::cloud_print::parse_stations(&groups, &devices)?})
        }
        "bhpan.quota" => {
            json!({"quota": ginkgo_upstream::codecs::bhpan::parse_quota(&input)?})
        }
        "bhpan.sub_objects" => {
            let scope: ginkgo_domain::features::bhpan::BhpanScope = decode(input["scope"].clone())?;
            let (items, next_marker) =
                ginkgo_upstream::codecs::bhpan::parse_sub_objects(&input["body"], scope)?;
            json!({"items": items, "next_marker": next_marker})
        }
        "bhpan.search" => {
            json!({"result": ginkgo_upstream::codecs::bhpan::parse_search_result(&input)?})
        }
        "bhpan.share_entry" => {
            let meta = ginkgo_upstream::codecs::bhpan::parse_share_link_meta(&input["meta"])?;
            let root = ginkgo_upstream::codecs::bhpan::parse_entry_item(&input["entry"])?;
            json!({
                "title": meta.title,
                "password_required": meta.password_required,
                "expires_at": meta.expires_at,
                "root": root,
            })
        }
        _ => return Err(AppError::new(ErrorCode::UnsupportedContract)),
    };
    Ok(value)
}
