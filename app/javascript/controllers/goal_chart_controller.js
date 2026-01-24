import { Controller } from "@hotwired/stimulus"
import Chart from "chart.js/auto"

export default class extends Controller {
  static targets = ["canvas"]
  static values = {
    events: Array,
    goalAmount: Number,
    paycheckAmount: Number,
    paycheckFrequencyDays: Number
  }

  connect() {
    this.renderChart()
  }

  disconnect() {
    if (this.chart) {
      this.chart.destroy()
    }
  }

  renderChart() {
    const events = (this.eventsValue || []).map((event) => ({
      ...event,
      date: new Date(event.date),
      txn: Number(event.txn)
    }))

    events.sort((a, b) => a.date - b.date)

    let runningTotal = 0
    const points = events.map((event) => {
      runningTotal += event.txn
      return {
        date: event.date,
        total: Number(runningTotal.toFixed(2)),
        sim: event.sim
      }
    })

    const labels = points.map((point) => point.date.toLocaleDateString())
    const totals = points.map((point) => point.total)
    const pointColors = points.map((point) => (point.sim ? "#f59e0b" : "#22d3ee"))

    const goalAmount = Number(this.goalAmountValue || 0)
    const projection = this.buildProjection(points, goalAmount, events)

    let allLabels = [...labels]
    let balanceData = [...totals]
    let goalData = labels.map(() => goalAmount)
    let pointColorsFull = [...pointColors]

    if (projection.labels.length > 0) {
      allLabels = [...labels, ...projection.labels]
      balanceData = [...totals, ...Array(projection.labels.length).fill(null)]
      goalData = allLabels.map(() => goalAmount)
      pointColorsFull = [...pointColors, ...Array(projection.labels.length).fill("rgba(0, 0, 0, 0)")]
    }

    const datasets = [
      {
        label: "Balance",
        data: balanceData,
        borderColor: "#38bdf8",
        backgroundColor: "rgba(56, 189, 248, 0.2)",
        pointBackgroundColor: pointColorsFull,
        pointRadius: 4,
        tension: 0.2,
        fill: true
      },
      {
        label: "Goal",
        data: goalData,
        borderColor: "#34d399",
        borderDash: [6, 6],
        pointRadius: 0,
        fill: false
      }
    ]

    if (projection.labels.length > 0) {
      datasets.push({
        label: "Projection",
        data: [...Array(points.length).fill(null), ...projection.values],
        borderColor: "#f472b6",
        borderDash: [4, 4],
        pointRadius: 0,
        fill: false
      })
    }

    this.chart = new Chart(this.canvasTarget, {
      type: "line",
      data: { labels: allLabels, datasets },
      options: {
        maintainAspectRatio: false,
        responsive: true,
        plugins: {
          legend: {
            labels: {
              color: "#e2e8f0"
            }
          },
          tooltip: {
            callbacks: {
              label: (context) => `${context.dataset.label}: ${context.parsed.y.toFixed(2)}`
            }
          }
        },
        scales: {
          x: {
            ticks: { color: "#94a3b8" },
            grid: { color: "rgba(148, 163, 184, 0.1)" }
          },
          y: {
            ticks: { color: "#94a3b8" },
            grid: { color: "rgba(148, 163, 184, 0.1)" }
          }
        }
      }
    })
  }

  buildProjection(points, goalAmount, events) {
    if (points.length < 2 || goalAmount <= 0) {
      return { labels: [], values: [] }
    }

    const last = points[points.length - 1]
    const velocityPerDay = this.velocityPerDay(events)

    if (velocityPerDay <= 0) {
      return { labels: [], values: [] }
    }

    const remaining = goalAmount - last.total
    if (remaining <= 0) {
      return { labels: [], values: [] }
    }

    const daysToGoal = Math.min(Math.ceil(remaining / velocityPerDay), 365)
    const labels = []
    const values = []

    for (let day = 1; day <= daysToGoal; day += 1) {
      const date = new Date(last.date)
      date.setDate(date.getDate() + day)
      labels.push(date.toLocaleDateString())
      values.push(Number((last.total + velocityPerDay * day).toFixed(2)))
    }

    return { labels, values }
  }

  velocityPerDay(events) {
    const cadenceAmount = Number(this.paycheckAmountValue || 0)
    const cadenceDays = Number(this.paycheckFrequencyDaysValue || 0)
    if (cadenceAmount > 0 && cadenceDays > 0) {
      return cadenceAmount / cadenceDays
    }

    const actualEvents = events.filter((event) => !event.sim)
    if (actualEvents.length < 2) {
      return 0
    }

    const sorted = [...actualEvents].sort((a, b) => a.date - b.date)
    const first = sorted[0]
    const last = sorted[sorted.length - 1]
    const days = Math.max(1, (last.date - first.date) / 86_400_000)
    const total = sorted.reduce((sum, event) => sum + Math.max(event.txn, 0), 0)
    return total / days
  }
}

