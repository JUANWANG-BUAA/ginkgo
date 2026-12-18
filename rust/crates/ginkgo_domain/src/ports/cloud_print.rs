use crate::{
    features::{
        cloud_print::{CloudPrintJob, CloudPrintOptions, CloudPrintPreview, CloudPrintStation},
        mutation::MutationOutcome,
    },
    AppError,
};

pub trait CloudPrintSource: Send + Sync {
    fn load_cloud_print_jobs(
        &self,
    ) -> impl std::future::Future<Output = Result<Vec<CloudPrintJob>, AppError>> + Send;

    fn load_cloud_print_preview(
        &self,
        job_id: &str,
        raw_create_time: &str,
        page: u32,
    ) -> impl std::future::Future<Output = Result<CloudPrintPreview, AppError>> + Send;

    fn load_cloud_print_stations(
        &self,
    ) -> impl std::future::Future<Output = Result<Vec<CloudPrintStation>, AppError>> + Send;
}

pub trait CloudPrintMutationSource: Send + Sync {
    fn upload_cloud_print_file(
        &self,
        name: &str,
        bytes: Vec<u8>,
        options: CloudPrintOptions,
    ) -> impl std::future::Future<Output = MutationOutcome> + Send;

    fn delete_cloud_print_job(
        &self,
        job_id: &str,
    ) -> impl std::future::Future<Output = MutationOutcome> + Send;
}
