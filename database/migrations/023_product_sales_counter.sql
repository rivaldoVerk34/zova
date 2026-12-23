-- 023_product_sales_counter.sql
-- products.total_sold = quantités des commandes PAYÉES (paid, preparing, shipped, delivered),
-- hors lignes remboursées. Recalculé à chaque changement de statut d'une commande :
-- une commande seulement créée, annulée ou remboursée n'est plus comptée comme une vente.
-- Idempotente.

CREATE OR REPLACE FUNCTION recount_product_sold(p_product UUID) RETURNS VOID
LANGUAGE sql SECURITY DEFINER SET search_path = public, pg_temp AS $fn$
  UPDATE products p SET total_sold = (
    SELECT coalesce(sum(oi.quantity), 0)
    FROM order_items oi JOIN orders o ON o.id = oi.order_id
    WHERE oi.product_id = p_product
      AND o.status::text IN ('paid', 'preparing', 'shipped', 'delivered')
      AND oi.refunded_at IS NULL)
  WHERE p.id = p_product;
$fn$;

CREATE OR REPLACE FUNCTION trg_recount_sold_on_order() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $fn$
BEGIN
  PERFORM recount_product_sold(oi.product_id) FROM (SELECT DISTINCT product_id FROM order_items WHERE order_id = NEW.id) oi;
  RETURN NULL;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_orders_recount_sold ON orders;
CREATE TRIGGER trg_orders_recount_sold
  AFTER UPDATE OF status ON orders
  FOR EACH ROW WHEN (OLD.status IS DISTINCT FROM NEW.status)
  EXECUTE FUNCTION trg_recount_sold_on_order();

CREATE OR REPLACE FUNCTION trg_recount_sold_on_item() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $fn$
BEGIN
  IF TG_OP = 'DELETE' THEN PERFORM recount_product_sold(OLD.product_id);
  ELSE PERFORM recount_product_sold(NEW.product_id); END IF;
  RETURN NULL;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_order_items_recount_sold ON order_items;
CREATE TRIGGER trg_order_items_recount_sold
  AFTER INSERT OR DELETE OR UPDATE OF refunded_at, quantity ON order_items
  FOR EACH ROW EXECUTE FUNCTION trg_recount_sold_on_item();

-- Remise en cohérence de l'existant
UPDATE products p SET total_sold = (
  SELECT coalesce(sum(oi.quantity), 0)
  FROM order_items oi JOIN orders o ON o.id = oi.order_id
  WHERE oi.product_id = p.id AND o.status::text IN ('paid','preparing','shipped','delivered') AND oi.refunded_at IS NULL);
