-- Run in the source database with SSMS. Map dbo.products and dbo.orders
-- and their columns to your schema first. Requires stable unique id keys.
IF OBJECT_ID(N'dbo.DataFlowChanges', N'U') IS NULL
BEGIN
 CREATE TABLE dbo.DataFlowChanges(
   seq bigint IDENTITY PRIMARY KEY,
   event_id uniqueidentifier NOT NULL DEFAULT NEWID() UNIQUE,
   kind nvarchar(32) NOT NULL,
   detail nvarchar(500) NOT NULL,
   picked bit NOT NULL DEFAULT 0
 );
 CREATE INDEX IX_DataFlow_pending ON dbo.DataFlowChanges(picked,seq);
END
GO
CREATE OR ALTER TRIGGER dbo.df_inventory_changes ON dbo.products
AFTER INSERT, UPDATE AS
BEGIN
 SET NOCOUNT ON;
 INSERT dbo.DataFlowChanges(kind,detail)
 SELECT CASE WHEN d.id IS NULL THEN N'Inventory INSERT' ELSE N'Inventory UPDATE' END,
 LEFT(CONCAT(i.code,N' | quantity: ',i.quantity,N' | ',i.name,N' | price: ',i.price),500)
 FROM inserted i LEFT JOIN deleted d ON d.id=i.id
 WHERE d.id IS NULL OR EXISTS (
 SELECT i.code,i.name,i.category,i.quantity,i.price,i.supplier
 EXCEPT SELECT d.code,d.name,d.category,d.quantity,d.price,d.supplier);
END
GO
CREATE OR ALTER TRIGGER dbo.df_order_changes ON dbo.orders
AFTER INSERT, UPDATE AS
BEGIN
 SET NOCOUNT ON;
 INSERT dbo.DataFlowChanges(kind,detail)
 SELECT CASE WHEN d.id IS NULL THEN N'Order INSERT' ELSE N'Order UPDATE' END,
 LEFT(CONCAT(i.number,N' | status: ',i.status,N' | amount: ',i.amount),500)
 FROM inserted i LEFT JOIN deleted d ON d.id=i.id
 WHERE d.id IS NULL OR EXISTS (
 SELECT i.number,i.customer_id,i.amount,i.status,i.order_date
 EXCEPT SELECT d.number,d.customer_id,d.amount,d.status,d.order_date);
END
GO
