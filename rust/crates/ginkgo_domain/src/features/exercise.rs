//! Counts from the selected sports category only. Missing is never zero.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ExerciseCounts {
    pub credited: Option<u32>,
    pub submitted: Option<u32>,
    pub td: Option<u32>,
    pub rewards: Option<u32>,
    pub week: Option<u32>,
    pub week_limit: Option<u32>,
    pub term_target: Option<u32>,
}
impl ExerciseCounts {
    pub fn total(&self) -> Option<u32> {
        self.credited?
            .checked_add(self.td?)?
            .checked_add(self.rewards?)
    }
    pub fn capped_week(&self) -> Option<u32> {
        Some(self.week?.min(self.week_limit?))
    }
}
