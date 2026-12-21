#include "core/qalculator.hpp"

namespace caelestia::shell {

QMutex Qalculator::s_calculatorMutex;

Qalculator::Qalculator(QObject* parent)
    : QObject(parent) {}

QString Qalculator::eval(const QString& expr, bool printExpr) {
    Q_UNUSED(printExpr);
    return expr.trimmed();
}

void Qalculator::evalAsync(const QString& expr) {
    ++m_generation;
    const QString trimmed = expr.trimmed();
    if (trimmed.isEmpty()) {
        clearResult();
        return;
    }
    setBusy(false);
    applyResult(m_generation, { trimmed, trimmed });
}

QString Qalculator::result() const {
    return m_result;
}

QString Qalculator::rawResult() const {
    return m_rawResult;
}

bool Qalculator::busy() const {
    return m_busy;
}

QPair<QString, QString> Qalculator::evaluate(const QString& expr) {
    const QString trimmed = expr.trimmed();
    return { trimmed, trimmed };
}

void Qalculator::applyResult(quint64 gen, const QPair<QString, QString>& res) {
    if (gen != m_generation)
        return;
    if (m_result != res.first) {
        m_result = res.first;
        emit resultChanged();
    }
    if (m_rawResult != res.second) {
        m_rawResult = res.second;
        emit rawResultChanged();
    }
}

void Qalculator::clearResult() {
    if (!m_result.isEmpty()) {
        m_result.clear();
        emit resultChanged();
    }
    if (!m_rawResult.isEmpty()) {
        m_rawResult.clear();
        emit rawResultChanged();
    }
    setBusy(false);
}

void Qalculator::setBusy(bool busy) {
    if (m_busy == busy)
        return;
    m_busy = busy;
    emit busyChanged();
}

} // namespace caelestia::shell
