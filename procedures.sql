CREATE OR ALTER PROCEDURE dbo.usp_RegisterPayment
    @orderId int,
    @paidAmount decimal(10,2),
    @paymentMethodName nvarchar(100) = NULL,
    @paymentStatusCode varchar(10) = 'ZAKS',
    @paymentMethodId int = NULL
AS 
BEGIN
   
    SET NOCOUNT ON; --turns off sending by sql 
    SET XACT_ABORT ON; --killing  the proedure in case of any error
    
    IF @paymentMethodId IS NULL
        SELECT @paymentMethodId = Id
        FROM dbo.paymentMethods
        WHERE methodName = @paymentMethodName;
   
    DECLARE @paymentStatusId int;
        SELECT @paymentStatusId = Id
        FROM dbo.paymentStatuses
        WHERE code = @paymentStatusCode;

    IF NOT EXISTS (SELECT 1 FROM dbo.paymentMethods WHERE Id = @paymentMethodId)
        THROW 50002, N'Niepoprawna metoda płatności.', 1;
    IF @paymentStatusId IS NULL
        THROW 50003, N'Nieznany status płatności.', 1;
    IF @paidAmount <= 0 
        THROW 50001, N'Kwota platnosci mniejsza niz zero',1;
    IF @paymentMethodName iS NULL AND @paymentMethodId IS NULL
        THROW 50002, N'niepoprawna metoda platnosci',1;

    BEGIN TRY
        BEGIN TRANSACTION;
            INSERT INTO dbo.payments (orderId, paidAmount, paymentStatusId, paymentMethodId)
            VALUES (@orderId, @paidAmount, @paymentStatusId, @paymentMethodId);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW
    END CATCH; 

    END;

GO

--skladanie zamowienia: rezerwuje towar ze stanu, a brakujace sztuki planuje do produkcji
CREATE OR ALTER PROCEDURE dbo.usp_CreateOrder
    @customerId int,
    @productId int,
    @quantity int,
    @orderId int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @available int, @price decimal(10,2), @hoursPerItem decimal(6,2);
    DECLARE @fromStock int, @missing int, @workDays int, @orderItemId int;
    DECLARE @startDate date, @endDate date, @deliveryDate date;
    DECLARE @today date = GETDATE();

    IF @quantity IS NULL OR @quantity <= 0
        THROW 50040, N'Ilość musi być większa od zera.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.customers WHERE Id = @customerId)
        THROW 50041, N'Nie ma takiego klienta.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.products WHERE Id = @productId AND isAvailableForSale = 1)
        THROW 50042, N'Nie ma takiego produktu albo nie jest w sprzedaży.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

            SELECT @available = stockQuantity - numOfReserved,
                   @price = furniturePrice,
                   @hoursPerItem = productionTimeInHours
            FROM dbo.products WITH (UPDLOCK)
            WHERE Id = @productId;

            SET @fromStock = CASE WHEN @available >= @quantity THEN @quantity ELSE @available END;
            SET @missing = @quantity - @fromStock;

            UPDATE dbo.products
            SET numOfReserved = numOfReserved + @fromStock
            WHERE Id = @productId;

            IF @missing > 0
            BEGIN
                SET @workDays = CEILING(@missing * @hoursPerItem / 8.0);

                SELECT @startDate = MIN(workDate)
                FROM dbo.workCalendar
                WHERE isWorkingDay = 1 AND workDate > @today;

                SELECT @endDate = workDate
                FROM dbo.workCalendar
                WHERE isWorkingDay = 1 AND workDate >= @startDate
                ORDER BY workDate
                OFFSET @workDays - 1 ROWS FETCH NEXT 1 ROWS ONLY;

                IF @endDate IS NULL
                    THROW 50043, N'Kalendarz pracy jest za krótki, żeby zaplanować produkcję.', 1;
            END;

            SELECT @deliveryDate = DATEADD(day, MAX(deliveryTimeInDays), ISNULL(@endDate, @today))
            FROM dbo.deliveryMethods;

            INSERT INTO dbo.orders (customerId, orderStatusId, estimatedDeliveryDate)
            SELECT @customerId, Id, @deliveryDate
            FROM dbo.orderStatuses
            WHERE code = 'NOWE';

            SET @orderId = SCOPE_IDENTITY();

            INSERT INTO dbo.orderItems (orderId, productId, quantity, unitPrice)
            VALUES (@orderId, @productId, @quantity, @price);

            SET @orderItemId = SCOPE_IDENTITY();

            IF @missing > 0
                INSERT INTO dbo.productionPlan (productId, orderItemId, quantity, startDate, plannedEndDate, productionStatusId)
                SELECT @productId, @orderItemId, @missing, @startDate, @endDate, Id
                FROM dbo.productionStatuses
                WHERE code = 'ZAPL';

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO