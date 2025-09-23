# team2section03-bitcoin-fintech
This is our project repository for CS131-Processing Big Data
Team Members:
- Linh Pham
- Leonardo Kildani
- Justin Nguyen
- Lazar Cankovic
- Kevin Ha

---

# Data Directory

This directory stores the **Bitcoin Historical Data** used in this project.  
The raw dataset itself is **not included in the repository** to keep the repo lightweight.

---

## Dataset Info
- **Name:** Bitcoin Historical Data
- **Source:** [Kaggle – mczielinski](https://www.kaggle.com/datasets/mczielinski/bitcoin-historical-data)
- **Description:** Minute-level Bitcoin trading data across multiple exchanges, from January 2012 onwards.

### Modifications to Data
- Remove "Timestamp" column and add "Year", "Month", "Day", "Time", "TimeOfDay" columns
- Added "Volume_Category" column, computed by splitting data by bitcoin halving dates and calculating quantiles; "Very Low", "Low", "Normal", "High", "Very High"
- Added "Candlestick_Type" column

---

## How to Download the Data

To make things easier, the dataset has already been downloaded from Kaggle and uploaded to a **shareable Google Drive folder**.

1. Go to the shared dataset folder on Google Drive:  
    [Google Drive Link](https://drive.google.com/drive/folders/181kFF6i_mIr3C1UzHy8Bz9Hr8HBxSHjj?usp=sharing)

2. Download the dataset (csv file) from Drive.

3. Open the dataset and move it into data directory

