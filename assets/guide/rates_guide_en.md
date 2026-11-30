**Guide to All Rates Used in the App**

**Usage, covered cases, formulas and numeric examples**

This document explains what the app actually does in the current version, not just a general table of rates.

# **1. How does the app read a work day?**

Every day in the work schedule has a date and a code. Before calculating, the app checks three things: the code type, whether the day is Sunday–Thursday or Friday/Saturday, and whether the date is a religious or national holiday. It then decides whether the hours go to the 150% group, the 200% group, or have no overtime.

| **What the app checks**                               | **What it decides**                     |
|-------------------------------------------------------|-----------------------------------------|
| Work type D, N, W, T, T\* or D/N                      | Number of hours and how they are counted |
| Site type: onshore fields or marine ports             | Whether Fri/Sat is 200% or 150%         |
| Religious or national holiday                         | Makes the day 200% for both site types  |
| Selected overtime hours                               | 1, 2, 3 or 4 hours on D/N               |

# **2. Base rates for the hour value**

| **Rate** | **Meaning**                          | **Where it is used**                          |
|----------|--------------------------------------|-----------------------------------------------|
| 100%     | Base hour value before any multiplier | Starting point for computing 150% and 200%    |
| 150%     | Base hour value × 1.5                | Value of hours classified in the 150% group   |
| 200%     | Base hour value × 2                  | Value of hours classified in the 200% group   |

Example: if the base hour value is 10 LYD, a 150% hour = 15 LYD and a 200% hour = 20 LYD. The number 1.5 does not mean 1.5 hours; it means paying the hour at a rate of 150%.

# **3. Extra D and N hours**

When you choose code D or N the app opens the overtime selector: 1, 2, 3 or 4. The number shown above the symbol is the number of hours counted, not the rate percentage.

| **Shown in the calendar** | **Meaning**                                              |
|---------------------------|----------------------------------------------------------|
| D² or N²                  | Two overtime hours selected                              |
| D³ or N³                  | Three overtime hours selected                            |
| D⁴ or N⁴                  | Four overtime hours selected                             |
| D¹⁰ or N¹⁰                | On a 200% day: 8 official hours + 2 overtime = 10 hours |

The permanent-hours type in the entries sets the default value when D/N is chosen: no permanent hours = 0, two hours = 2, four hours = 4. A specific day can be changed without changing the default for the other days.

# **4. Full difference between onshore fields and marine ports**

## **A. Onshore fields**

In onshore fields, Friday and Saturday are treated as 200% days, and a religious or national holiday is treated as 200% whatever the weekday.

| **Code and case**            | **What is counted**                   | **Rate**          |
|------------------------------|---------------------------------------|-------------------|
| D/N Sunday to Thursday       | Selected overtime hours only          | 150%              |
| D/N on Friday or Saturday    | 8 official hours + overtime hours     | 200%              |
| D/N on religious/national holiday | 8 official hours + overtime hours | 200%              |
| W Sunday to Thursday         | No overtime hours                     | Neither 150% nor 200% |
| W on Friday or Saturday      | 8 overtime hours                      | 200%              |
| W on religious/national holiday | 8 overtime hours                   | 200%              |

**Onshore field examples:**

- D with two hours on Tuesday: 2 hours × 150%, shown as D².

- D with two hours on Friday: (8 + 2) = 10 hours × 200%, shown as D¹⁰.

- W on Thursday: no overtime hours, no 150% or 200% value.

- W on Friday: 8 hours × 200%, shown as W⁸.

## **B. Marine ports**

In marine ports, all D/N hours on regular days and on Friday and Saturday are paid at 150%. The only exception is a religious or national holiday, which is 200% even if it falls on a Friday or Saturday.

| **Code and case**            | **What is counted**                   | **Rate**       | **Gold frame** |
|------------------------------|---------------------------------------|----------------|----------------|
| D/N Sunday to Thursday       | Selected overtime hours only          | 150%           | No             |
| D/N on a regular Fri/Sat     | Selected overtime hours only          | 150%           | No             |
| D/N on religious/national holiday | 8 official hours + overtime hours | 200%           | Yes            |
| W Sunday to Thursday         | No overtime hours                     | No overtime rate | No           |
| W on a regular Fri/Sat       | Normal work, no overtime hours        | No overtime rate | No           |
| W on religious/national holiday | 8 overtime hours                   | 200%           | Yes            |

**Marine port examples:**

- D with two hours on a regular Friday: 2 hours × 150%, shown as D², no gold frame.

- D with two hours on a national holiday: (8 + 2) = 10 hours × 200%, shown as D¹⁰ with a gold frame.

- W on a regular Saturday: normal work without overtime, shown as W only, no gold frame.

- W on a national holiday that falls on a Saturday: 8 hours × 200%, shown as W⁸ with a gold frame.

# **5. What exactly W means**

Code W means a normal work day. But on a 200% day the eight official working hours become overtime hours. So W does not always mean no hours; it depends on the day and the site type.

| **Site type**  | **Regular day Sun–Thu** | **Non-holiday Fri/Sat** | **Religious or national holiday** |
|----------------|-------------------------|-------------------------|-----------------------------------|
| Onshore fields | W, no overtime          | W⁸ × 200%               | W⁸ × 200%                         |
| Marine ports   | W, no overtime          | W, no overtime          | W⁸ × 200%                         |

# **6. Code T and the hidden hours**

Code T means leaving on leave, and the app does not write the hours above it in the calendar. However, it has an internal calculation when the month contains D/N.

| **Case**                          | **Internal calculation** | **Shown in calendar** |
|-----------------------------------|--------------------------|-----------------------|
| No D/N in the month               | Day with no hours        | T                     |
| Onshore: regular day with D/N     | 4 hours × 150%           | T                     |
| Onshore: Fri/Sat or holiday       | 12 hours × 200%          | T                     |
| Marine: regular Fri/Sat           | 4 hours × 150%           | T                     |
| Marine: religious/national holiday | 12 hours × 200%         | T                     |

The day after T is added as a no-hours day under the app rules, except when T moves into the start of a new month. Code T\* means return from leave and is counted with no overtime. Code D/N means shift swap and is counted with no overtime.

# **7. Ramadan 150%**

The Ramadan 150% box is not a daily calendar code; it is an extra value in the day-split box. Each day entered there equals 7 hours at the 150% rate.

| **Item**                    | **Use**                   |
|-----------------------------|---------------------------|
| One Ramadan 150% day        | 7 hours × 150% hour value |
| Maximum in the input        | 30 days                   |
| Added to total 150% hours   | Ramadan days × 7          |

# **8. Area allowance — values and when it is used**

The area allowance is not a 150% or 200% rate. It is a fixed daily amount added for each counted work day in the total days, and its value depends on the site type and length of service.

| **Work type**  | **Length of service** | **Amount per day** |
|----------------|-----------------------|--------------------|
| Onshore fields | Under 5 years         | 56 LYD             |
| Onshore fields | 5 to 10 years         | 68 LYD             |
| Onshore fields | 10 to 15 years        | 74 LYD             |
| Onshore fields | Over 15 years         | 81 LYD             |
| Marine ports   | Under 5 years         | 46 LYD             |
| Marine ports   | 5 to 10 years         | 58 LYD             |
| Marine ports   | 10 to 15 years        | 65 LYD             |
| Marine ports   | Over 15 years         | 70 LYD             |

**Total area allowance = daily area allowance × total work days. Example: 20 work days and a daily value of 56 LYD = 1,120 LYD.**

# **9. Total additions formula**

**Total additions = basic salary + productivity bonus + excellence allowance + total area allowance + value of 150% hours + value of 200% hours**

Value of 150% hours = (D/N and T hours classified 150% + Ramadan 150% days × 7) × 150% hour value.

Value of 200% hours = total hours classified 200% × 200% hour value.

# **10. Deductions and taxes — rate and what it applies to**

| **Deduction or tax**         | **Rate** | **Applies to**                                                                                           |
|------------------------------|----------|----------------------------------------------------------------------------------------------------------|
| Social security              | 5.125%   | The entire total additions                                                                               |
| Social solidarity            | 1%       | Basic salary + productivity bonus + excellence allowance + (total work days × daily area allowance)     |
| Income tax — first bracket   | 5%       | First 833.33 LYD of the net amount after insurance and solidarity                                        |
| Income tax — second bracket  | 10%      | The remainder after 833.33 LYD and after deducting the personal exemption                                |

## **Personal exemption by marital status**

| **Status**                 | **Exemption before the second bracket** |
|----------------------------|------------------------------------------|
| Single                     | 150 LYD                                  |
| Married, no dependents     | 200 LYD                                  |
| Married with dependents    | 250 LYD                                  |

The app computes the net after insurance and solidarity, then applies 5% to the first 833.33 LYD. It then subtracts the personal exemption for the status and applies 10% to the remaining part only. If the remainder is negative, the app uses zero.

# **11. Day and hour breakdown**

**Total days = days with no hours + 150% days + 200% days. This number is also used for the area allowance and field leave.**

150% hours and 200% hours do not mean the number of days. One 200% day may equal 8, 10 or 12 hours depending on the code and case.

| **Item**         | **Function**                                                         |
|------------------|----------------------------------------------------------------------|
| No hours         | Work days that produce no overtime but may count in total days       |
| 150% days        | Number of days classified 150%                                       |
| 200% days        | Number of days classified 200%                                       |
| 150% hours       | Hours multiplied by the 150% hour value                              |
| 200% hours       | Hours multiplied by the 200% hour value                              |
| Total days       | Sum of the three previous day counts                                 |

# **12. Leave and the 14/14 rule**

| **Item**            | **Rate or rule**                  | **How it is used**                                  |
|---------------------|-----------------------------------|-----------------------------------------------------|
| Work system         | 14 work days against 14 days off  | The app compares monthly work days with the target 14 |
| Field leave balance | Change = total work days − 14     | The excess is added and the shortfall is deducted   |
| C                   | Field leave                       | Fills the empty days when you press Save            |
| V                   | Annual leave                      | Each V day deducts one day from the annual balance  |
| Annual addition     | Added in January                  | The value is set by the user in the entries         |

- 14 work days: no change to the field leave balance.

- 16 work days: two days are added to the field leave balance.

- 10 work days: four days are deducted from the field leave balance.

- The balance can be positive or negative.

# **13. Home screen switches**

There is a switch to enable or disable the 150% hours calculation and another to enable or disable the 200% hours calculation. When a switch is off, the value of that group in the salary becomes 0 LYD, while the hours remain visible in the day breakdown.

# **Quick summary: when is each rate used?**

| **Rate**    | **Used when**                                                                                                                                              |
|-------------|------------------------------------------------------------------------------------------------------------------------------------------------------------|
| 150%        | D/N hours Sun–Thu; D/N hours on all days in marine ports unless it is an official holiday; T hours classified 150%; Ramadan days                           |
| 200%        | D/N or W on Fri/Sat in onshore fields; any D/N/W on a religious or national holiday; T cases classified 200%                                              |
| No overtime | W Sun–Thu; W on a regular Fri/Sat in marine ports; T\* and D/N; T in a month with no D/N                                                                   |

# **Notice**

**This file describes the calculation logic programmed in the current version of the app. The rates should be reviewed against internal regulations or the competent employer before being adopted as an official or legal reference.**
