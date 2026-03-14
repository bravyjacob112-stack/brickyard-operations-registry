;; title: brickyard_operations_registry
;; version: 1.0.0
;; summary: Smart contract for Brickyard Operations Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant CONTRACT-OWNER tx-sender)

(define-data-var total-operations uint u0)
(define-data-var registry-active bool true)

(define-map operations
  { operation-id: uint }
  {
    name: (string-ascii 100),
    kiln-temperature: uint,
    batch-size: uint,
    status: (string-ascii 20),
    operator: principal,
    created-at: uint,
    completed-at: uint
  }
)

(define-map operators
  { operator-address: principal }
  {
    name: (string-ascii 50),
    license-valid: bool,
    total-batches: uint,
    registered-at: uint
  }
)

(define-map kiln-inventory
  { kiln-id: uint }
  {
    capacity: uint,
    current-load: uint,
    last-maintenance: uint,
    status: (string-ascii 20)
  }
)

(define-read-only (get-operation (operation-id uint))
  (map-get? operations { operation-id: operation-id })
)

(define-read-only (get-operator-info (operator principal))
  (map-get? operators { operator-address: operator })
)

(define-read-only (get-total-operations)
  (ok (var-get total-operations))
)

(define-public (register-operator (name (string-ascii 50)))
  (let ((operator-exists (map-get? operators { operator-address: tx-sender })))
    (if (is-some operator-exists)
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set operators
          { operator-address: tx-sender }
          {
            name: name,
            license-valid: true,
            total-batches: u0,
            registered-at: burn-block-height
          }
        )
        (ok true)
      )
    )
  )
)

(define-public (start-operation
  (operation-name (string-ascii 100))
  (kiln-temp uint)
  (batch-size uint)
)
  (let (
    (operator-info (map-get? operators { operator-address: tx-sender }))
    (op-id (+ (var-get total-operations) u1))
  )
    (if (is-none operator-info)
      (err ERR-UNAUTHORIZED)
      (begin
        (map-set operations
          { operation-id: op-id }
          {
            name: operation-name,
            kiln-temperature: kiln-temp,
            batch-size: batch-size,
            status: "active",
            operator: tx-sender,
            created-at: burn-block-height,
            completed-at: u0
          }
        )
        (var-set total-operations op-id)
        (ok op-id)
      )
    )
  )
)

(define-public (complete-operation (operation-id uint))
  (let ((operation (map-get? operations { operation-id: operation-id })))
    (if (is-none operation)
      (err ERR-NOT-FOUND)
      (let ((op (unwrap-panic operation)))
        (if (not (is-eq (get operator op) tx-sender))
          (err ERR-UNAUTHORIZED)
          (begin
            (map-set operations
              { operation-id: operation-id }
              (merge op { status: "completed", completed-at: burn-block-height })
            )
            (ok true)
          )
        )
      )
    )
  )
)

(define-public (update-kiln-status (kiln-id uint) (new-status (string-ascii 20)) (current-load uint))
  (let ((kiln (map-get? kiln-inventory { kiln-id: kiln-id })))
    (if (is-none kiln)
      (err ERR-NOT-FOUND)
      (begin
        (map-set kiln-inventory
          { kiln-id: kiln-id }
          (merge (unwrap-panic kiln) { status: new-status, current-load: current-load })
        )
        (ok true)
      )
    )
  )
)

(define-public (register-kiln (kiln-id uint) (capacity uint))
  (let ((kiln-exists (map-get? kiln-inventory { kiln-id: kiln-id })))
    (if (is-some kiln-exists)
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set kiln-inventory
          { kiln-id: kiln-id }
          {
            capacity: capacity,
            current-load: u0,
            last-maintenance: burn-block-height,
            status: "operational"
          }
        )
        (ok true)
      )
    )
  )
)
