
(define-map routes
  { route-id: uint }
  { operator: principal, stops-count: uint, distance-km: uint, estimated-time: uint }
)

(define-map route-stops
  { route-id: uint, stop-index: uint }
  { location-id: uint, arrival-time: uint, passenger-count: uint }
)

(define-map optimization-history
  { optimization-id: uint }
  { route-id: uint, cost-saved: uint, time-saved: uint, timestamp: uint }
)

(define-data-var next-route-id uint u0)
(define-data-var next-optimization-id uint u0)
(define-data-var platform-admin principal tx-sender)

(define-public (register-route (stops-count uint) (distance-km uint) (estimated-time uint))
  (begin
    (asserts! (> stops-count u0) (err u1))
    (asserts! (> distance-km u0) (err u2))
    (let ((route-id (var-get next-route-id)))
      (begin
        (map-set routes { route-id: route-id }
          { operator: tx-sender, stops-count: stops-count, distance-km: distance-km, estimated-time: estimated-time }
        )
        (var-set next-route-id (+ route-id u1))
        (ok route-id)
      )
    )
  )
)

(define-public (add-stop (route-id uint) (stop-index uint) (location-id uint) (arrival-time uint) (passenger-count uint))
  (begin
    (asserts! (is-some (map-get? routes { route-id: route-id })) (err u3))
    (ok (map-set route-stops { route-id: route-id, stop-index: stop-index }
      { location-id: location-id, arrival-time: arrival-time, passenger-count: passenger-count }
    ))
  )
)

(define-public (record-optimization (route-id uint) (cost-saved uint) (time-saved uint))
  (begin
    (asserts! (is-eq tx-sender (var-get platform-admin)) (err u4))
    (asserts! (is-some (map-get? routes { route-id: route-id })) (err u3))
    (let ((optimization-id (var-get next-optimization-id)))
      (begin
        (map-set optimization-history { optimization-id: optimization-id }
          { route-id: route-id, cost-saved: cost-saved, time-saved: time-saved, timestamp: u0 }
        )
        (var-set next-optimization-id (+ optimization-id u1))
        (ok optimization-id)
      )
    )
  )
)

(define-public (optimize-route (route-id uint) (new-distance-km uint) (new-time uint))
  (begin
    (asserts! (is-eq tx-sender (var-get platform-admin)) (err u4))
    (let ((current-route (unwrap! (map-get? routes { route-id: route-id }) (err u3))))
      (let (
        (old-distance (get distance-km current-route))
        (old-time (get estimated-time current-route))
        (cost-delta (if (< new-distance-km old-distance) (- old-distance new-distance-km) u0))
        (time-delta (if (< new-time old-time) (- old-time new-time) u0))
      )
        (begin
          (map-set routes { route-id: route-id }
            { operator: (get operator current-route), stops-count: (get stops-count current-route), distance-km: new-distance-km, estimated-time: new-time }
          )
          (ok { cost-saved: cost-delta, time-saved: time-delta })
        )
      )
    )
  )
)

(define-read-only (get-route (route-id uint))
  (map-get? routes { route-id: route-id })
)

(define-read-only (get-stop (route-id uint) (stop-index uint))
  (map-get? route-stops { route-id: route-id, stop-index: stop-index })
)

(define-read-only (get-optimization (optimization-id uint))
  (map-get? optimization-history { optimization-id: optimization-id })
)

(define-read-only (get-platform-admin)
  (var-get platform-admin)
)

