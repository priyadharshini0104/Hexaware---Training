using System.Text;

const double TaxRate = 0.05;
const double RebateRate = 0.02;

RunLoanEligibilityEngine();
RunUtilityBillingCalculator(TaxRate, RebateRate);
RunInsurancePremiumBands(args);

static void RunLoanEligibilityEngine()
{
    var applicants = new List<LoanApplicant>
    {
        new(1, 28, 85000, 18000, 780, "Salaried", 1),
        new(2, 35, 60000, 22000, 710, "SelfEmployed", 2),
        new(3, 19, 40000, 5000, 690, "Salaried", 0),
        new(4, 42, 0, 10000, 740, "Salaried", 1),
        new(5, -5, 50000, 2000, 700, "Salaried", 0),
        new(6, 51, 95000, 25000, 950, "Salaried", 1),
        new(7, 30, 72000, 12000, 660, "Salaried", 3),
        new(8, 45, 110000, 20000, 810, "Salaried", 1),
        new(9, 26, 65000, 14000, 735, "Contract", 1),
        new(10, 39, 90000, 15000, 760, "Salaried", 0)
    };

    const int dailyApprovalLimit = 4;
    int approvedCount = 0;

    Console.WriteLine("Applicant | Decision | Product | Rate%");
    foreach (var app in applicants)
    {
        if (app.Age < 0 || app.MonthlyIncome <= 0 || app.CreditScore is < 300 or > 900)
        {
            Console.WriteLine($"{app.Id} | INVALID | N/A | 0.0");
            continue;
        }

        if (approvedCount >= dailyApprovalLimit)
            break;

        bool ageOk = app.Age is >= 21 and <= 60;
        bool emiOk = app.ExistingEmi <= app.MonthlyIncome * 0.5;
        bool empOk = app.EmploymentType is "Salaried" or "SelfEmployed";
        bool loansOk = app.ExistingLoans <= 3;

        var (product, rate) = app.CreditScore switch
        {
            >= 780 => ("PrimeHome", 8.25),
            >= 720 => ("StandardLoan", 9.50),
            >= 650 => ("FlexiLoan", 11.75),
            _ => ("SecuredOnly", 14.00)
        };

        string decision = (ageOk && emiOk && empOk && loansOk && app.CreditScore >= 650)
            ? "APPROVED"
            : "REJECTED";

        if (decision == "APPROVED")
            approvedCount++;

        Console.WriteLine($"{app.Id} | {decision} | {product} | {rate:F2}");
    }
}

static void RunUtilityBillingCalculator(double taxRate, double rebateRate)
{
    int[] boundaries = [100, 101, 200, 201, 400, 401];
    string[] categories = ["domestic", "commercial", "industrial"];

    foreach (var units in boundaries)
    {
        foreach (var category in categories)
        {
            double bill = CalculateSlabBill(units);
            double fixedCharge = category switch
            {
                "domestic" => 75.0,
                "commercial" => 250.0,
                "industrial" => 600.0,
                _ => 0.0
            };

            double surcharge = units > 400 ? bill * 0.10 : 0.0;
            double tax = 0;
            double total = bill + fixedCharge;

            CalculateTotals(ref total, out tax, ref surcharge, taxRate, rebateRate, units);

            var sb = new StringBuilder();
            sb.Append($"Units={units}, Cat={category}, Total={total:F2}, Tax={tax:F2}, Surcharge={surcharge:F2}");
            Console.WriteLine(sb.ToString());
        }
    }

    try
    {
        checked
        {
            int maxVal = int.MaxValue;
            int overflowed = maxVal + 1;
            Console.WriteLine(overflowed);
        }
    }
    catch (OverflowException)
    {
        Console.WriteLine("Overflow detected in checked block.");
    }

    object boxed = 42;
    int unboxed = (int)boxed;
    string? nullableStr = null;
    Console.WriteLine($"Boxed={boxed}, Unboxed={unboxed}, Convert={Convert.ToString(nullableStr)}");
}

static double CalculateSlabBill(int units)
{
    int s1 = Math.Min(units, 100);
    int s2 = Math.Clamp(units - 100, 0, 100);
    int s3 = Math.Clamp(units - 200, 0, 200);
    int s4 = Math.Max(units - 400, 0);
    return (s1 * 3.0) + (s2 * 4.5) + (s3 * 6.5) + (s4 * 8.0);
}

static void CalculateTotals(
    ref double total,
    out double tax,
    ref double surcharge,
    double taxRate,
    double rebateRate,
    int units,
    params double[] extraFees)
{
    double fees = extraFees.Sum();
    tax = total * taxRate;
    double rebate = units <= 100 ? total * rebateRate : 0.0;
    total = total + tax + surcharge + fees - rebate;
}

static void RunInsurancePremiumBands(string[] args)
{
    string batchFile = args.Length > 0 ? args[0] : "applicants.csv";
    string mode = args.Length > 1 ? args[1] : "strict";

    var profiles = new List<(string Name, int Age, bool Smoker, double WeightKg, double HeightM, int Term, int? PriorClaims)>
    {
        ("Asha", 26, false, 60, 1.68, 20, null),
        ("Ravi", 34, true, 92, 1.72, 15, 1),
        ("Meena", 42, false, 58, 1.60, 25, 0),
        ("Karthik", 52, false, 88, 1.70, 10, 2),
        ("Divya", 29, false, 52, 1.62, 30, null),
        ("Suresh", 47, true, 102, 1.75, 15, 1),
        ("Nila", 31, false, 64, 1.66, 20, 0),
        ("Arun", 60, false, 78, 1.74, 10, null)
    };

    Console.WriteLine($"Batch={batchFile}, Mode={mode}");
    for (int i = 0; i < profiles.Count; i++)
    {
        var p = profiles[i];
        double bmi = p.WeightKg / (p.HeightM * p.HeightM);
        int claims = p.PriorClaims ?? 0;
        claims ??= 0;

        var applicantClass = new ApplicantClass { Name = p.Name, Age = p.Age, IsSmoker = p.Smoker, Bmi = bmi, TermYears = p.Term };
        var applicantRecord = new ApplicantRecord(p.Name, p.Age, p.Smoker, bmi, p.Term);

        string band = applicantClass switch
        {
            { IsSmoker: true } => "HighRisk",
            { Bmi: >= 30 } => "Elevated",
            { Age: < 35, Bmi: < 25 } => "Preferred",
            _ => "Standard"
        };

        Console.WriteLine($"{i + 1}. {applicantRecord} | Band={band} | Claims={claims} | ClassName={applicantClass.Name}");
    }

    var s1 = new PointStruct { X = 10, Y = 20 };
    var s2 = s1;
    s2.X = 99;
    Console.WriteLine($"Struct copy: s1.X={s1.X}, s2.X={s2.X}");
}

record LoanApplicant(int Id, int Age, double MonthlyIncome, double ExistingEmi, int CreditScore, string EmploymentType, int ExistingLoans);

sealed class ApplicantClass
{
    public required string Name { get; init; }
    public required int Age { get; init; }
    public required bool IsSmoker { get; init; }
    public required double Bmi { get; init; }
    public required int TermYears { get; init; }
}

sealed record ApplicantRecord(string Name, int Age, bool IsSmoker, double Bmi, int TermYears);

struct PointStruct
{
    public int X;
    public int Y;
}