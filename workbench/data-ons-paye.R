# This is a work in progress
# Currently only extracting the sheets that I'm immediately using

# when metadata is written into edd_dict, this should be retrieved from edd_dict$page_url[edd_dict$id == "RTISA"]
page_url <- "https://www.ons.gov.uk/employmentandlabourmarket/peopleinwork/earningsandworkinghours/datasets/realtimeinformationstatisticsreferencetableseasonallyadjusted"

meta <- extract_ons_metadata(page_url)

file_path <- file.path("data-raw", basename(meta$files))

download.file(meta$files, file_path, mode = "wb")

sheets <- readxl::excel_sheets(file_path)
sheets <- sheets[!grepl("Index", sheets)] # drops index sheet
variable_names <- sub("[0-9]{1,2}\\. ", "", sheets) # drops leading numbers from sheet names

# handling variable publishing dates ----
# some parts of this dataset are only updated every three months rather than every month

# sheets 1-18 are updated every month
# sheets 19-22 (LAU) are updated every three months (mar, jun, sep, dec)
# sheets 23-31 are updated every month
# sheets 32-35 (NUTS1/Age) are updated every three months (jan, apr, jul, oct)
# sheets 36-39 (NUTS1/Sector) are updated every three months (feb, may, aug, nov)

# TODO need to extract/insert mmm into file path (rtisa[mmm][yyyy])
substr(basename(meta$files), 6, 8) |> match(tolower(month.abb))

# handling variable publishing formats ----
# some parts of this dataset have different formats
# default handling is to temp load the worksheet and find which row "Date" exists in col 1
# and then use this as the header row on final load.

# sheets 7-22 (NUTS1/2/3/LAU) use header row (as above) and row above that for geography codes
# sheets 7-22 (NUTS1/2/3/LAU) have a column where row above header is blank and header is "UK"
# sheets 23-26 (Industry) use header row (as above) and row above that for industry codes (SIC07 Section)
# sheets 23-26 (Industry) have a column where row above header is blank and header is "UK"
# sheets 32-35 (NUTS1/Age) use header row (as above) and row above that for geography_name: age_name
# sheets 32-35 (NUTS1/Age) have a column where row above header is blank and header is "UK"
# sheets 36-39 (NUTS1/Sector) use header row (as above) and row above that for geography_name: industry_name
# sheets 36-39 (NUTS1/Sector) have a column where row above header is blank and header is "UK"

# extract sheet 1 - payrolled employees ----
temp <- readxl::read_excel(file_path, sheet = sheets[1], col_names = FALSE)
header_row <- which(grepl("Date", temp[ , 1, drop = TRUE]))
readxl::read_excel(file_path, sheet = sheets[1], skip = header_row - 1) |> 
  dplyr::mutate(
    dataset = "RTISA", .before = 1,
    dates = date_text_to_df(Date)
  ) |> 
  tidyr::unnest(dates, names_sep = ".") |> 
  tidyr::pivot_longer(
    dplyr::where(is.numeric),
    names_to = "variable.name",
    values_drop_na = TRUE
  ) |> 
  arrow::write_parquet("~/Projects/economic-update/data/rti-employees.parquet")

# extract sheet 11 - employees (NUTS2) ----
temp <- readxl::read_excel(file_path, sheet = sheets[11], col_names = FALSE)
header_row <- which(grepl("Date", temp[ , 1, drop = TRUE]))

source("https://raw.githubusercontent.com/ChristianSpence/Fixing-column-headers/refs/heads/main/merge_column_names.R")

merge_column_names(temp, (header_row - 1):(header_row), sep = ":") |> 
# readxl::read_excel(file_path, sheet = sheets[11], skip = header_row - 1) |> 
  dplyr::mutate(
    dataset = "RTISA", .before = 1,
    dates = date_text_to_df(Date)
  ) |> 
  tidyr::unnest(dates, names_sep = ".") |> 
  dplyr::mutate(
    dplyr::across(-(1:4), as.numeric)
  ) |> 
  tidyr::pivot_longer(
    dplyr::where(is.numeric),
    names_to = "geography.name",
    values_drop_na = TRUE
  ) |> 
  tidyr::separate(
    geography.name, c("geography.code", "geography.name"), ":"
  ) |> 
  dplyr::mutate(
    variable.name = variable_names[11],
    variable.code = variable.name
  ) |> 
  arrow::write_parquet("~/Projects/economic-update/data/rti-employees-nuts2.parquet")

# extract sheet 23 - Employees (Industry) ----
temp <- readxl::read_excel(file_path, sheet = sheets[23], col_names = FALSE)
header_row <- which(grepl("Date", temp[ , 1, drop = TRUE]))

source("https://raw.githubusercontent.com/ChristianSpence/Fixing-column-headers/refs/heads/main/merge_column_names.R")

merge_column_names(temp, (header_row - 1):(header_row), sep = ":") |> 
# readxl::read_excel(file_path, sheet = sheets[11], skip = header_row - 1) |> 
  dplyr::mutate(
    dataset = "RTISA", .before = 1,
    dates = date_text_to_df(Date)
  ) |> 
  tidyr::unnest(dates, names_sep = ".") |> 
  dplyr::mutate(
    dplyr::across(-(1:4), as.numeric)
  ) |> 
  tidyr::pivot_longer(
    dplyr::where(is.numeric),
    names_to = "industry.name",
    values_drop_na = TRUE
  ) |> 
  tidyr::separate(
    industry.name, c("industry.code", "industry.name"), ":"
  ) |> 
  dplyr::mutate(
    variable.name = variable_names[23],
    variable.code = variable.name
  ) |> 
  arrow::write_parquet("~/Projects/economic-update/data/rti-employees-industry.parquet")


# extract sheet 36 - Employees (Region & Industry) ----
temp <- readxl::read_excel("data-raw/rtisaaug2026.xlsx", sheet = sheets[36], col_names = FALSE)
header_row <- which(grepl("Date", temp[ , 1, drop = TRUE]))

source("https://raw.githubusercontent.com/ChristianSpence/Fixing-column-headers/refs/heads/main/merge_column_names.R")

# merge_column_names(temp, (header_row - 1):(header_row), sep = ":") |> 
readxl::read_excel("data-raw/rtisaaug2026.xlsx", sheet = sheets[36], skip = header_row - 1) |> 
  dplyr::mutate(
    dataset = "RTISA", .before = 1,
    dates = date_text_to_df(Date)
  ) |> 
  tidyr::unnest(dates, names_sep = ".") |> 
  dplyr::mutate(
    dplyr::across(-(1:4), as.numeric)
  ) |> 
  tidyr::pivot_longer(
    dplyr::where(is.numeric),
    names_to = "industry.name",
    values_drop_na = TRUE
  ) |> 
  dplyr::mutate(
    industry.name = dplyr::case_when(
      industry.name == "UK" ~ "UK: All industries",
      TRUE ~ industry.name
    )
  ) |> 
  tidyr::separate(
    industry.name, c("geography.name", "industry.name"), ": "
  ) |> 
  dplyr::mutate(
    variable.name = variable_names[36],
    variable.code = variable.name
  ) |> 
  arrow::write_parquet("~/Projects/economic-update/data/rti-employees-region-industry.parquet")




# ons_paye <- lapply(sheets[1], function(sht) {
#   temp <- readxl::read_excel(file_path, sheet = sht, col_names = FALSE)


#   return(temp)
# })

#   header_row <- which(grepl("Date", ons_paye[[1]][ , 1, drop = TRUE]))

#   # check if more than one header row
#   x <- ons_paye[[1]][6 - 1, ] |> as.character() |> is.na() |> sum()
#   x >= length(ons_paye[[1]][6 - 1, ] |> as.character())
