//! Account-bound library cloud print bridge (`print.lib.buaa.edu.cn`).
//!
//! Upload and delete use an independent single-flight write lock (`CLOUD_PRINT_WRITE`)
//! and `with_session_submit` so slow queue reads never block file uploads, while
//! double taps are rejected locally without queuing a second upstream write.
use super::*;
use ginkgo_core::features::{
    cloud_print::{
        validate_cloud_print_file, CloudPrintColor, CloudPrintDuplex, CloudPrintJob,
        CloudPrintOptions, CloudPrintPaper, CloudPrintStation, CloudPrintStationState,
    },
    mutation::MutationOutcome,
};

#[derive(Clone, Copy)]
pub enum CloudPrintColorDto {
    BlackWhite,
    Color,
}

#[derive(Clone, Copy)]
pub enum CloudPrintPaperDto {
    Auto,
    A4,
    A3,
}

#[derive(Clone, Copy)]
pub enum CloudPrintDuplexDto {
    Simplex,
    ShortEdge,
    LongEdge,
}

pub struct CloudPrintOptionsDto {
    pub color: CloudPrintColorDto,
    pub paper: CloudPrintPaperDto,
    pub duplex: CloudPrintDuplexDto,
    pub copies: u32,
    pub page_from: Option<u32>,
    pub page_to: Option<u32>,
    pub convert_jpeg_to_pdf: bool,
}

pub struct CloudPrintJobDto {
    pub id: String,
    pub name: String,
    pub date: String,
    pub time: String,
    pub raw_create_time: String,
    pub pages: Option<u32>,
    pub copies: u32,
}

pub struct CloudPrintJobsResponse {
    pub jobs: Vec<CloudPrintJobDto>,
    pub failure: Option<FailureCode>,
    pub failure_detail: Option<String>,
}

pub struct CloudPrintPreviewResponse {
    pub png_bytes: Option<Vec<u8>>,
    pub failure: Option<FailureCode>,
    pub failure_detail: Option<String>,
}

#[derive(Clone, Copy)]
pub enum CloudPrintStationStateDto {
    Idle,
    Busy,
    Unavailable,
    Closed,
}

pub struct CloudPrintStationDto {
    pub name: String,
    pub group: Option<String>,
    pub state: CloudPrintStationStateDto,
    pub papers: Vec<String>,
    pub capabilities: Vec<String>,
}

pub struct CloudPrintStationsResponse {
    pub stations: Vec<CloudPrintStationDto>,
    pub failure: Option<FailureCode>,
    pub failure_detail: Option<String>,
}

static CLOUD_PRINT_WRITE: tokio::sync::Mutex<()> = tokio::sync::Mutex::const_new(());

fn to_domain_options(dto: CloudPrintOptionsDto) -> CloudPrintOptions {
    CloudPrintOptions {
        color: match dto.color {
            CloudPrintColorDto::BlackWhite => CloudPrintColor::BlackWhite,
            CloudPrintColorDto::Color => CloudPrintColor::Color,
        },
        paper: match dto.paper {
            CloudPrintPaperDto::Auto => CloudPrintPaper::Auto,
            CloudPrintPaperDto::A4 => CloudPrintPaper::A4,
            CloudPrintPaperDto::A3 => CloudPrintPaper::A3,
        },
        duplex: match dto.duplex {
            CloudPrintDuplexDto::Simplex => CloudPrintDuplex::Simplex,
            CloudPrintDuplexDto::ShortEdge => CloudPrintDuplex::ShortEdge,
            CloudPrintDuplexDto::LongEdge => CloudPrintDuplex::LongEdge,
        },
        copies: dto.copies,
        page_from: dto.page_from,
        page_to: dto.page_to,
        convert_jpeg_to_pdf: dto.convert_jpeg_to_pdf,
    }
}

fn job_dto(job: CloudPrintJob) -> CloudPrintJobDto {
    CloudPrintJobDto {
        id: job.id,
        name: job.name,
        date: job.date,
        time: job.time,
        raw_create_time: job.raw_create_time,
        pages: job.pages,
        copies: job.copies,
    }
}

fn station_dto(station: CloudPrintStation) -> CloudPrintStationDto {
    CloudPrintStationDto {
        name: station.name,
        group: station.group,
        state: match station.state {
            CloudPrintStationState::Idle => CloudPrintStationStateDto::Idle,
            CloudPrintStationState::Busy => CloudPrintStationStateDto::Busy,
            CloudPrintStationState::Unavailable => CloudPrintStationStateDto::Unavailable,
            CloudPrintStationState::Closed => CloudPrintStationStateDto::Closed,
        },
        papers: station.papers,
        capabilities: station.capabilities,
    }
}

fn map_submit_outcome(outcome: SubmitOutcome<MutationOutcome>) -> MutationResponse {
    match outcome {
        SubmitOutcome::Completed(result) => mutation_response(result),
        SubmitOutcome::GateTimeout => MutationResponse {
            state: "notSubmitted".into(),
            message: "当前会话忙，未发送云打印请求，请稍后重试".into(),
        },
        SubmitOutcome::InFlightTimeout => MutationResponse {
            state: "uncertain".into(),
            message: "云打印请求超时，结果待核实；请刷新待打印列表确认，勿重复提交".into(),
        },
    }
}

pub async fn load_cloud_print_jobs(expected_account: String) -> CloudPrintJobsResponse {
    let result = with_session_read(|| async {
        let s = bound_service(&expected_account)?;
        s.load_cloud_print_jobs().await
    })
    .await;
    match result {
        Ok(jobs) => CloudPrintJobsResponse {
            jobs: jobs.into_iter().map(job_dto).collect(),
            failure: None,
            failure_detail: None,
        },
        Err(error) => {
            let (code, detail) = failure(&error);
            CloudPrintJobsResponse {
                jobs: vec![],
                failure: code,
                failure_detail: detail,
            }
        }
    }
}

pub async fn load_cloud_print_preview(
    expected_account: String,
    job_id: String,
    raw_create_time: String,
    page: u32,
) -> CloudPrintPreviewResponse {
    let result = with_session_read(|| async {
        let s = bound_service(&expected_account)?;
        s.load_cloud_print_preview(&job_id, &raw_create_time, page)
            .await
    })
    .await;
    match result {
        Ok(preview) => CloudPrintPreviewResponse {
            png_bytes: Some(preview.png_bytes),
            failure: None,
            failure_detail: None,
        },
        Err(error) => {
            let (code, detail) = failure(&error);
            CloudPrintPreviewResponse {
                png_bytes: None,
                failure: code,
                failure_detail: detail,
            }
        }
    }
}

pub async fn load_cloud_print_stations(expected_account: String) -> CloudPrintStationsResponse {
    let result = with_session_read(|| async {
        let s = bound_service(&expected_account)?;
        s.load_cloud_print_stations().await
    })
    .await;
    match result {
        Ok(stations) => CloudPrintStationsResponse {
            stations: stations.into_iter().map(station_dto).collect(),
            failure: None,
            failure_detail: None,
        },
        Err(error) => {
            let (code, detail) = failure(&error);
            CloudPrintStationsResponse {
                stations: vec![],
                failure: code,
                failure_detail: detail,
            }
        }
    }
}

pub async fn upload_cloud_print_file(
    expected_account: String,
    name: String,
    bytes: Vec<u8>,
    options: CloudPrintOptionsDto,
) -> MutationResponse {
    let domain_options = to_domain_options(options);
    let Ok(kind) = validate_cloud_print_file(&name, bytes.len()) else {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "文件格式或大小不符合要求（需 1 B 至 32 MiB）".into(),
        };
    };
    if domain_options.validate_for_file(kind.is_image).is_err() {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "打印参数无效，未上传文档".into(),
        };
    }
    let Ok(_write) = CLOUD_PRINT_WRITE.try_lock() else {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "云打印操作正在处理，请勿重复提交".into(),
        };
    };
    let outcome = with_session_submit(|| async move {
        match bound_service(&expected_account) {
            Ok(s) => {
                s.upload_cloud_print_file(&name, bytes, domain_options)
                    .await
            }
            Err(_) => MutationOutcome::not_submitted("账号已变化，未上传文档"),
        }
    })
    .await;
    map_submit_outcome(outcome)
}

pub async fn delete_cloud_print_job(expected_account: String, job_id: String) -> MutationResponse {
    let Ok(_write) = CLOUD_PRINT_WRITE.try_lock() else {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "云打印操作正在处理，请勿重复提交".into(),
        };
    };
    let outcome = with_session_submit(|| async move {
        match bound_service(&expected_account) {
            Ok(s) => s.delete_cloud_print_job(&job_id).await,
            Err(_) => MutationOutcome::not_submitted("账号已变化，未删除文档"),
        }
    })
    .await;
    map_submit_outcome(outcome)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test(start_paused = true)]
    async fn upload_rejects_invalid_inputs_and_busy_write_gate_as_not_submitted() {
        let invalid = upload_cloud_print_file(
            "sy2501001".into(),
            "malware.exe".into(),
            vec![1, 2, 3],
            CloudPrintOptionsDto {
                color: CloudPrintColorDto::BlackWhite,
                paper: CloudPrintPaperDto::A4,
                duplex: CloudPrintDuplexDto::Simplex,
                copies: 1,
                page_from: None,
                page_to: None,
                convert_jpeg_to_pdf: true,
            },
        )
        .await;
        assert_eq!(invalid.state, "notSubmitted");

        let held = CLOUD_PRINT_WRITE.lock().await;
        let busy = upload_cloud_print_file(
            "sy2501001".into(),
            "report.pdf".into(),
            b"%PDF-1.4".to_vec(),
            CloudPrintOptionsDto {
                color: CloudPrintColorDto::BlackWhite,
                paper: CloudPrintPaperDto::A4,
                duplex: CloudPrintDuplexDto::Simplex,
                copies: 1,
                page_from: None,
                page_to: None,
                convert_jpeg_to_pdf: true,
            },
        )
        .await;
        assert_eq!(busy.state, "notSubmitted");
        drop(held);

        assert_eq!(
            map_submit_outcome(SubmitOutcome::GateTimeout).state,
            "notSubmitted"
        );
        assert_eq!(
            map_submit_outcome(SubmitOutcome::InFlightTimeout).state,
            "uncertain"
        );
    }
}
