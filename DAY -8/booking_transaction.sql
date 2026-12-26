SET NOCOUNT ON;

DECLARE @FlightId INT = 501;
DECLARE @FlightDate DATE = '2026-12-30';
DECLARE @SeatNumber VARCHAR(10) = '12A';
DECLARE @PassengerName VARCHAR(100) = 'Priya';
DECLARE @RetryCount INT = 0;
DECLARE @MaxRetries INT = 3;

WHILE @RetryCount <= @MaxRetries
BEGIN
    BEGIN TRY
        SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
        BEGIN TRAN;

        DECLARE @IsAvailable BIT;

        SELECT @IsAvailable = is_available
        FROM flight_seats WITH (UPDLOCK, ROWLOCK)
        WHERE flight_id = @FlightId
          AND flight_date = @FlightDate
          AND seat_number = @SeatNumber;

        IF @IsAvailable IS NULL OR @IsAvailable = 0
            THROW 50010, 'Seat is already booked or unavailable.', 1;

        UPDATE flight_seats
        SET is_available = 0
        WHERE flight_id = @FlightId
          AND flight_date = @FlightDate
          AND seat_number = @SeatNumber;

        INSERT INTO bookings (flight_id, flight_date, seat_number, passenger_name, booked_at)
        VALUES (@FlightId, @FlightDate, @SeatNumber, @PassengerName, GETDATE());

        COMMIT TRAN;
        BREAK;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRAN;

        IF ERROR_NUMBER() = 1205 AND @RetryCount < @MaxRetries
        BEGIN
            SET @RetryCount += 1;
            WAITFOR DELAY '00:00:01';
            CONTINUE;
        END;

        THROW;
    END CATCH;
END;