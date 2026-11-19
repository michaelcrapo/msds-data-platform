{{ config(
    partition_by={'field':'purchase_date', 'data_type': 'date'},
    cluster_by=['customer_unique_id']
) }}

with orders as (
    select * from {{ ref('int_orders') }}
    where is_delivered
),

order_categories as (
    select 
        order_id,

        -- highest spent item and category
        array_agg(
            -- returns first value not null in match, then use unknown for null
            coalesce(categories.product_category_name_english, products.product_category_name, 'unknown')
            order by items.price desc, items.order_item_id
            limit 1
        )[offset(0)] as top_category

    from {{ ref('stg_order_items') }} as items
    left join {{ ref('stg_products') }} as products using (product_id)
    left join {{ ref('stg_product_categories') }} as categories using (product_category_name)
    group by order_id
),
customers as (
    select 
        customer_id,
        customer_state
    from {{ ref('stg_customers') }}
),

final as (
    select
        -- ids and keys
        order_id,
        customer_id,
        customer_unique_id,

        -- dates
        purchased_at,
        date(purchased_at) as purchase_date,

        -- purhcase data
        order_total,
        total_paid,

        -- experience:
        delivery_delay_days,
        (delivery_delay_days > 0) as is_late,
        review_score,
        has_review_comment,

        -- other
        item_count,
        main_payment_type,
        order_categories.top_category,
        customers.customer_state


    from orders
    left join order_categories using (order_id)
    left join customers using (customer_id)
)

select * from final