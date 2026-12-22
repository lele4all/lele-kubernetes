-- Runs once, when the database volume is empty. Idempotent anyway, so it is safe to run by hand.
create table if not exists products (
    id    integer generated always as identity primary key,
    name  text           not null check (length(name) between 1 and 100),
    price numeric(10, 2) not null check (price > 0)
);

insert into products (name, price)
select * from (values
    ('LeLe mug', 12.90),
    ('LeLe sticker pack', 4.50),
    ('LeLe hoodie', 49.00)
) as seed (name, price)
where not exists (select 1 from products);
