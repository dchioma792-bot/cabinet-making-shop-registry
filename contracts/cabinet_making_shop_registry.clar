;; title: cabinet_making_shop_registry
;; version: 1.0.0
;; summary: Smart contract for Cabinet Making Shop Registry

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-INVALID-INPUT (err u400))

(define-data-var total-shops uint u0)
(define-data-var registry-active bool true)

(define-map shops
  { shop-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    location: (string-ascii 150),
    phone: (string-ascii 20),
    specialization: (string-ascii 100),
    created-at: uint,
    verified: bool,
    rating: uint
  }
)

(define-map shop-owners
  { owner: principal }
  { shop-id: uint }
)

(define-map work-orders
  { order-id: uint }
  {
    shop-id: uint,
    client-name: (string-ascii 100),
    description: (string-ascii 200),
    status: (string-ascii 20),
    created-at: uint,
    completion-date: uint
  }
)

(define-data-var total-orders uint u0)

(define-public (register-shop (name (string-ascii 100)) (location (string-ascii 150)) (phone (string-ascii 20)) (specialization (string-ascii 100)))
  (let
    (
      (shop-id (+ (var-get total-shops) u1))
      (owner tx-sender)
    )
    (asserts! (var-get registry-active) ERR-UNAUTHORIZED)
    (asserts! (is-none (map-get? shop-owners { owner: owner })) ERR-ALREADY-EXISTS)
    (map-set shops
      { shop-id: shop-id }
      {
        owner: owner,
        name: name,
        location: location,
        phone: phone,
        specialization: specialization,
        created-at: burn-block-height,
        verified: false,
        rating: u0
      }
    )
    (map-set shop-owners { owner: owner } { shop-id: shop-id })
    (var-set total-shops shop-id)
    (ok shop-id)
  )
)

(define-public (verify-shop (shop-id uint))
  (let
    (
      (shop (unwrap! (map-get? shops { shop-id: shop-id }) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (map-set shops
      { shop-id: shop-id }
      (merge shop { verified: true })
    )
    (ok true)
  )
)

(define-public (update-shop-rating (shop-id uint) (new-rating uint))
  (let
    (
      (shop (unwrap! (map-get? shops { shop-id: shop-id }) ERR-NOT-FOUND))
    )
    (asserts! (<= new-rating u5) ERR-INVALID-INPUT)
    (asserts! (is-eq tx-sender (get owner shop)) ERR-UNAUTHORIZED)
    (map-set shops
      { shop-id: shop-id }
      (merge shop { rating: new-rating })
    )
    (ok true)
  )
)

(define-public (create-work-order (shop-id uint) (client-name (string-ascii 100)) (description (string-ascii 200)))
  (let
    (
      (shop (unwrap! (map-get? shops { shop-id: shop-id }) ERR-NOT-FOUND))
      (order-id (+ (var-get total-orders) u1))
    )
    (asserts! (is-eq tx-sender (get owner shop)) ERR-UNAUTHORIZED)
    (map-set work-orders
      { order-id: order-id }
      {
        shop-id: shop-id,
        client-name: client-name,
        description: description,
        status: "pending",
        created-at: burn-block-height,
        completion-date: u0
      }
    )
    (var-set total-orders order-id)
    (ok order-id)
  )
)

(define-public (complete-work-order (order-id uint))
  (let
    (
      (order (unwrap! (map-get? work-orders { order-id: order-id }) ERR-NOT-FOUND))
      (shop-id (get shop-id order))
      (shop (unwrap! (map-get? shops { shop-id: shop-id }) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get owner shop)) ERR-UNAUTHORIZED)
    (map-set work-orders
      { order-id: order-id }
      (merge order { status: "completed", completion-date: burn-block-height })
    )
    (ok true)
  )
)

(define-read-only (get-shop (shop-id uint))
  (map-get? shops { shop-id: shop-id })
)

(define-read-only (get-shop-by-owner (owner principal))
  (map-get? shop-owners { owner: owner })
)

(define-read-only (get-work-order (order-id uint))
  (map-get? work-orders { order-id: order-id })
)
