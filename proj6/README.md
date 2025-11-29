\# 📊 Project 6: Bitcoin Data Pipeline Overview



This README provides a high-level overview of our pipeline for Project 6, covering data preparation, ETL using \*\*PySpark/Dataproc Serverless\*\*, and subsequent data visualization and model training.



-----



\## 1\\. Data Preparation



\### 1.1. Creating the GCS Bucket



A new Google Cloud Storage (GCS) bucket, named `proj-6-final`, was created in the Google Cloud UI using default configurations. This bucket serves as the central location for raw data, code, and processed output.



\### 1.2. Data Upload and Ingestion



The historical Bitcoin data was sourced from \*\*Kaggle\*\* as a `.csv` file: `https://www.kaggle.com/datasets/mczielinski/bitcoin-historical-data`.



To move the data from a Google Drive to our GCS bucket, the following steps were executed in the \*\*Google Cloud Shell\*\*:



1\.  \*\*Download from Drive:\*\* The `gdown` utility was used to fetch the file based on its Drive ID:

&nbsp;   ```bash

&nbsp;   python -m gdown --id 1lkW3LwjoHVpXAhxvghu5Qd49xHQQ7znQ

&nbsp;   ```

2\.  \*\*Upload to GCS:\*\* The downloaded CSV was then copied to the designated path within the bucket:

&nbsp;   ```bash

&nbsp;   gsutil cp btcusd\_1-min\_data.csv gs://proj-6-final/data/btc\_data.csv

&nbsp;   ```



\### 1.3. PySpark ETL \& Dataproc Serverless Run



The \*\*PySpark ETL script\*\*, `btcusd\_pipeline.py`, was developed locally and uploaded to the GCS bucket (`gs://proj-6-final/code/`). This script handles the Extract, Transform, and Load (ETL) process for the raw data.



The script was executed using \*\*Dataproc Serverless\*\* for a scalable, managed PySpark environment.



\#### \*\*Execution Commands:\*\*



The Dataproc Serverless job was submitted with the following commands in Google Shell, using specific properties to control resource allocation:



```bash

\# Set environment variables

> export REGION=us-west2; export BUCKET=proj-6-final; export CODE\_URI=gs://proj-6-final/code/btcusd\_pipeline.py



\# Submit the PySpark batch job

> gcloud dataproc batches submit pyspark "$CODE\_URI" \\

&nbsp; --region="$REGION" \\

&nbsp; --deps-bucket="gs://$BUCKET" \\

&nbsp; --properties="\\

spark.dynamicAllocation.enabled=false,\\

spark.driver.cores=4,\\

spark.driver.memory=8g,\\

spark.executor.instances=2,\\

spark.executor.cores=4,\\

spark.executor.memory=4g"

```



\### 1.4. Output Structure



Upon successful completion of the Dataproc job, the \*\*processed and partitioned data\*\* was stored in the output directory: `gs://proj-6-final/output/`.



&nbsp; \* \*\*Example Output File:\*\*

&nbsp;   ```

&nbsp;   gs://proj-6-final/output/partition\_30\_id=1/part-00000-cb3bc412-97d3-4077-a339-ea92d601817f.c000.snappy.parquet

&nbsp;   ```



-----



\## 2\\. Data Visualization, Model Training \& Evaluation



\### 2.1. BigQuery Notebook Environment



\*\*BigQuery Notebooks\*\* were utilized to directly connect to the processed data in the GCS bucket. An \*\*interactive Dataproc session\*\* was created to run the notebook code, providing the necessary compute resources.



The work for visualization and modeling is contained in the following files:



&nbsp; \* \*\*Data Visualization:\*\* `Proj\_6\_Final\_BTC\_Data\_Viz.ipynb`

&nbsp; \* \*\*Model Training \& Evaluation:\*\* `Proj\_6\_Final\_BTC\_Model.ipynb`

