# Clean the Kaggle tables, summarise each one per applicant, and join them into one modelling table.
# Put the Kaggle CSV files in data/ first (see README). Writes data/applicants.csv and data/balanced.csv.
library(data.table)

path <- function(f) file.path("data", f)
zero <- function(d) { for (j in names(d)) if (is.numeric(d[[j]])) set(d, which(is.na(d[[j]])), j, 0); d }
load <- function(f, cols) zero(fread(path(f), select = c("SK_ID_CURR", cols)))

# ---- 1. Applications: one row per applicant, keeping columns with little missing data
applications <- fread(path("application_train.csv"), na.strings = c("", "NA"), select = c(
  "SK_ID_CURR", "TARGET", "NAME_CONTRACT_TYPE", "CODE_GENDER", "FLAG_OWN_CAR", "FLAG_OWN_REALTY", "AMT_INCOME_TOTAL", "AMT_CREDIT", "AMT_ANNUITY",
  "NAME_INCOME_TYPE", "NAME_EDUCATION_TYPE", "NAME_FAMILY_STATUS", "NAME_HOUSING_TYPE", "DAYS_BIRTH", "DAYS_EMPLOYED", "DAYS_REGISTRATION",
  "DAYS_ID_PUBLISH", "OCCUPATION_TYPE", "CNT_FAM_MEMBERS", "REGION_RATING_CLIENT_W_CITY", "WEEKDAY_APPR_PROCESS_START", "REG_REGION_NOT_LIVE_REGION",
  "LIVE_REGION_NOT_WORK_REGION", "REG_CITY_NOT_LIVE_CITY", "REG_CITY_NOT_WORK_CITY", "LIVE_CITY_NOT_WORK_CITY", "ORGANIZATION_TYPE", "EXT_SOURCE_2",
  "FONDKAPREMONT_MODE", "HOUSETYPE_MODE", "WALLSMATERIAL_MODE", "EMERGENCYSTATE_MODE", "OBS_30_CNT_SOCIAL_CIRCLE", "DEF_30_CNT_SOCIAL_CIRCLE",
  "DEF_60_CNT_SOCIAL_CIRCLE", "DAYS_LAST_PHONE_CHANGE"))

# ---- 2. Credit history: summarise every other table to one row per applicant
previous <- load("previous_application.csv", c("AMT_CREDIT", "AMT_ANNUITY", "AMT_APPLICATION", "AMT_DOWN_PAYMENT", "AMT_GOODS_PRICE",
                                               "RATE_INTEREST_PRIMARY", "RATE_INTEREST_PRIVILEGED", "CNT_PAYMENT"))[, .(
  avg_amt_credit = mean(AMT_CREDIT), avg_annuity = mean(AMT_ANNUITY), avg_amt_application = mean(AMT_APPLICATION),
  avg_downpayment = mean(AMT_DOWN_PAYMENT), avg_goods_price = mean(AMT_GOODS_PRICE), avg_interest_primary = mean(RATE_INTEREST_PRIMARY),
  avg_interest_priviledged = mean(RATE_INTEREST_PRIVILEGED), total_payment = sum(CNT_PAYMENT)), by = SK_ID_CURR]

bureau <- load("bureau.csv", c("DAYS_CREDIT", "CREDIT_DAY_OVERDUE", "AMT_CREDIT_MAX_OVERDUE", "CNT_CREDIT_PROLONG", "AMT_CREDIT_SUM",
                               "AMT_CREDIT_SUM_DEBT", "AMT_CREDIT_SUM_LIMIT", "AMT_CREDIT_SUM_OVERDUE"))[, .(
  avg_days_credit = mean(DAYS_CREDIT), avg_credit_overdue = mean(CREDIT_DAY_OVERDUE), avg_creditmax_overdue = mean(AMT_CREDIT_MAX_OVERDUE),
  count_credit_prolong = sum(CNT_CREDIT_PROLONG), avg_credit_sum = mean(AMT_CREDIT_SUM), avg_credit_debt = mean(AMT_CREDIT_SUM_DEBT),
  avg_credit_limit = mean(AMT_CREDIT_SUM_LIMIT), avg_amt_overdue = mean(AMT_CREDIT_SUM_OVERDUE)), by = SK_ID_CURR]

installments <- load("installments_payments.csv", c("NUM_INSTALMENT_VERSION", "DAYS_INSTALMENT", "DAYS_ENTRY_PAYMENT", "AMT_INSTALMENT", "AMT_PAYMENT"))[, .(
  total_installment_version = sum(NUM_INSTALMENT_VERSION), avg_days_installment = mean(DAYS_INSTALMENT), avg_days_payment = mean(DAYS_ENTRY_PAYMENT),
  avg_amt_installment = mean(AMT_INSTALMENT), avg_amt_payment = sum(AMT_PAYMENT)), by = SK_ID_CURR]   # a total, despite the name

cash <- load("POS_CASH_balance.csv", c("CNT_INSTALMENT", "CNT_INSTALMENT_FUTURE", "SK_DPD"))[, .(
  cnt_installments = sum(CNT_INSTALMENT), cnt_installments_future = sum(CNT_INSTALMENT_FUTURE), avg_sk_dpd = mean(SK_DPD)), by = SK_ID_CURR]

# ---- 3. Join, then fill numeric gaps with the column average
applicants <- Reduce(function(x, y) merge(x, y, by = "SK_ID_CURR", all.x = TRUE), list(applications, previous, bureau, installments, cash))
for (j in setdiff(names(applicants), c("SK_ID_CURR", "TARGET"))) if (is.numeric(applicants[[j]])) {
  applicants[[j]] <- as.numeric(applicants[[j]])
  set(applicants, which(is.na(applicants[[j]])), j, mean(applicants[[j]], na.rm = TRUE))
}
applicants <- na.omit(applicants)                     # drops applicants with unknown occupation or housing details
fwrite(applicants, path("applicants.csv"))

# ---- 4. Balance the classes: every default, plus the same number of repaid loans
set.seed(7)
defaults <- applicants[TARGET == 1]
balanced <- rbind(defaults, applicants[TARGET == 0][sample(.N, nrow(defaults))])
fwrite(balanced, path("balanced.csv"))
cat(sprintf("%s applicants, %.1f%% defaulted; balanced set: %s rows\n", format(nrow(applicants), big.mark = ","), 100 * mean(applicants$TARGET), format(nrow(balanced), big.mark = ",")))
