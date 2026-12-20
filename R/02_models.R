# Compare logistic regressions on held-out applicants: the original class mix, then the balanced data
# with every variable, with Boruta's picks, and with stepwise AIC's picks. Writes results.csv.
suppressPackageStartupMessages({ library(data.table); library(caret); library(pROC) })

read_table <- function(f) {
  d <- as.data.frame(fread(file.path("data", f), stringsAsFactors = TRUE))
  d$SK_ID_CURR <- NULL
  d$TARGET <- factor(d$TARGET, levels = c(0, 1), labels = c("repaid", "default"))
  d
}

# Variables each method kept in the 2022 project. See original/ for the selection runs.
boruta <- TARGET ~ NAME_CONTRACT_TYPE + CODE_GENDER + AMT_INCOME_TOTAL + AMT_CREDIT + AMT_ANNUITY + NAME_INCOME_TYPE + NAME_EDUCATION_TYPE +
  NAME_FAMILY_STATUS + DAYS_BIRTH + DAYS_EMPLOYED + DAYS_REGISTRATION + DAYS_ID_PUBLISH + OCCUPATION_TYPE + REGION_RATING_CLIENT_W_CITY +
  ORGANIZATION_TYPE + EXT_SOURCE_2 + DEF_30_CNT_SOCIAL_CIRCLE + DEF_60_CNT_SOCIAL_CIRCLE + DAYS_LAST_PHONE_CHANGE + avg_amt_credit + avg_annuity +
  avg_amt_application + avg_downpayment + avg_goods_price + total_payment + avg_days_credit + avg_credit_overdue + avg_creditmax_overdue +
  avg_credit_sum + avg_credit_debt + avg_credit_limit + avg_amt_overdue + total_installment_version + avg_days_installment + avg_days_payment +
  avg_amt_installment + avg_amt_payment + cnt_installments + cnt_installments_future + avg_sk_dpd
step_aic <- TARGET ~ NAME_CONTRACT_TYPE + CODE_GENDER + FLAG_OWN_CAR + NAME_INCOME_TYPE + NAME_FAMILY_STATUS + NAME_HOUSING_TYPE + DAYS_BIRTH +
  DAYS_EMPLOYED + DAYS_ID_PUBLISH + OCCUPATION_TYPE + REGION_RATING_CLIENT_W_CITY + REG_REGION_NOT_LIVE_REGION + EXT_SOURCE_2 + HOUSETYPE_MODE +
  WALLSMATERIAL_MODE + DEF_60_CNT_SOCIAL_CIRCLE + avg_amt_credit + avg_annuity + avg_amt_application + avg_interest_primary +
  avg_interest_priviledged + total_payment + avg_days_credit + avg_credit_overdue + avg_credit_sum + avg_credit_debt + avg_amt_overdue +
  total_installment_version + avg_days_installment + cnt_installments + cnt_installments_future + avg_sk_dpd

evaluate <- function(name, formula, data, cutoff) {
  set.seed(7)
  held_out <- -createDataPartition(data$TARGET, p = 0.8, list = FALSE)
  train <- data[-seq_len(nrow(data))[held_out], ]; test <- data[held_out, ]
  for (v in names(which(sapply(train, is.factor)))) test <- test[test[[v]] %in% unique(train[[v]]), ]   # rare levels seen only in the test set
  fit <- suppressWarnings(glm(formula, data = train, family = binomial))
  p <- suppressWarnings(predict(fit, test, type = "response"))
  cm <- confusionMatrix(factor(ifelse(p > cutoff, "default", "repaid"), levels = levels(test$TARGET)), test$TARGET, positive = "default")
  data.frame(model = name, test_rows = nrow(test), accuracy = cm$overall[["Accuracy"]], defaults_caught = cm$byClass[["Sensitivity"]],
             repaid_correct = cm$byClass[["Specificity"]], auc = as.numeric(auc(roc(test$TARGET, p, quiet = TRUE))))
}

all_rows <- read_table("applicants.csv"); balanced <- read_table("balanced.csv")
results <- rbind(
  evaluate("Original class mix, all variables", TARGET ~ ., all_rows, 0.5),
  evaluate("Balanced, all variables", TARGET ~ ., balanced, 0.49),
  evaluate("Balanced, Boruta variables", boruta, balanced, 0.49),
  evaluate("Balanced, stepwise AIC variables", step_aic, balanced, 0.49))
results[-(1:2)] <- round(results[-(1:2)], 3)
print(results, row.names = FALSE)
write.csv(results, "results.csv", row.names = FALSE)
