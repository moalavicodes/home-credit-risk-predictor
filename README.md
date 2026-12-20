# Home Credit Risk Predictor

Estimates how likely a loan applicant is to default, using their application and their past borrowing. It is built for lenders whose customers have little or no credit history.

It uses the [Home Credit Default Risk](https://www.kaggle.com/competitions/home-credit-default-risk) data from Kaggle: 307,511 loan applications plus several tables of past loans, payments and credit records.

## How it works

1. **Clean and join.** Each history table is summarised to one row per applicant (average past credit, overdue amounts, instalments paid) and joined to the application.
2. **Balance.** Only about 8% of applicants defaulted, so a model trained on everyone simply predicts "repaid". The models train on every default plus an equal number of repaid loans.
3. **Choose variables.** Logistic regression is compared with all variables, with the set chosen by Boruta, and with the set chosen by stepwise AIC.

## Results

Measured on applicants held out from training (20%):

| Model | Accuracy | Defaults caught | Repaid loans identified | AUC |
|---|---|---|---|---|
| Original class mix, all variables | 92.4% | 0.2% | 100% | 0.73 |
| Balanced, all variables | 63.8% | 64.7% | 63.0% | 0.70 |
| Balanced, Boruta variables | 63.9% | 64.3% | 63.5% | 0.70 |
| Balanced, stepwise AIC variables | 63.6% | 63.7% | 63.5% | 0.70 |

- **High accuracy can mislead.** The first model is 92% accurate because it almost never predicts a default.
- **Fewer variables work just as well.** Both selection methods match the full model, so the simpler versions are easier to explain at no cost.
- The balanced figures describe a 50/50 test set. On the real mix of applicants, more of the flagged loans would be false alarms.

The 2022 version reached 64% to 67% on a different random sample.

## Run it

You need R with `data.table`, `caret` and `pROC`.

1. Download the data from [Kaggle](https://www.kaggle.com/competitions/home-credit-default-risk/data) and put these files in `data/`: `application_train.csv`, `previous_application.csv`, `bureau.csv`, `installments_payments.csv`, `POS_CASH_balance.csv`.
2. From this folder:

```bash
Rscript R/01_prepare.R
Rscript R/02_models.R
```

The data is not included here because it belongs to the Kaggle competition.

## Files

- `R/` the pipeline, tidied in 2026 so it runs from the raw files
- `original/` the class project notebook from 2022, including the variable selection runs
- `results.csv` the output behind the table above

Started as a four-person class project at Drexel University in fall 2022.
