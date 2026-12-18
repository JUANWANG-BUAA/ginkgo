//! Library cloud print application commands over narrow read/write ports.
use super::*;
use crate::features::cloud_print::{
    validate_cloud_print_file, validate_job_id, CloudPrintJob, CloudPrintOptions,
    CloudPrintPreview, CloudPrintStation,
};

impl<U: CloudPrintSource> Workspace<U> {
    pub async fn load_cloud_print_jobs(&self) -> Result<Vec<CloudPrintJob>, AppError> {
        self.upstream.load_cloud_print_jobs().await
    }

    pub async fn load_cloud_print_preview(
        &self,
        job_id: &str,
        raw_create_time: &str,
        page: u32,
    ) -> Result<CloudPrintPreview, AppError> {
        validate_job_id(job_id)?;
        if page == 0 {
            return Err(AppError::invalid());
        }
        self.upstream
            .load_cloud_print_preview(job_id, raw_create_time, page)
            .await
    }

    pub async fn load_cloud_print_stations(&self) -> Result<Vec<CloudPrintStation>, AppError> {
        self.upstream.load_cloud_print_stations().await
    }
}

impl<U: CloudPrintMutationSource> Workspace<U> {
    pub async fn upload_cloud_print_file(
        &self,
        name: &str,
        bytes: Vec<u8>,
        options: CloudPrintOptions,
    ) -> MutationOutcome {
        let Ok(kind) = validate_cloud_print_file(name, bytes.len()) else {
            return MutationOutcome::not_submitted("文件格式或大小不符合要求（需 1 B 至 32 MiB）");
        };
        if options.validate_for_file(kind.is_image).is_err() {
            return MutationOutcome::not_submitted("打印参数无效，未上传文档");
        }
        self.upstream
            .upload_cloud_print_file(name, bytes, options)
            .await
    }

    pub async fn delete_cloud_print_job(&self, job_id: &str) -> MutationOutcome {
        if validate_job_id(job_id).is_err() {
            return MutationOutcome::not_submitted("文档编号无效，未删除");
        }
        self.upstream.delete_cloud_print_job(job_id).await
    }
}
