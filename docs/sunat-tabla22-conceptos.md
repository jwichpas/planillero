# SUNAT Tabla 22: Ingresos, Tributos y Descuentos

Este documento resume los principales **códigos y conceptos** utilizados en la **Tabla 22 del PDT PLAME**, que sirve para registrar **ingresos, descuentos, aportes y tributos** en la planilla electrónica de trabajadores en Perú.

## Estructura de la Tabla

Cada concepto incluye:
- **Código**: Identificador del concepto (ej. 0101, 0401)
- **Descripción**: Nombre del ingreso, descuento o tributo
- **Afectaciones**: A qué aportes y retenciones aplica

## 1. Ingresos Principales (Códigos 0100-0199)

### Remuneración Base
| Código | Descripción | Observaciones |
|--------|-------------|-------------|
| 0121 | Remuneración o jornal básico | Base de cálculo para beneficios |
| 0122 | Remuneración permanente | Incluye sueldos fijos |
| 0101 | Alimentación principal en dinero | Imponible |
| 0102 | Alimentación principal en especie | Imponible |

### Horas Extras y Trabajo Especial
| Código | Descripción |
|--------|-------------|
| 0105 | Horas extras (25%) |
| 0106 | Horas extras (35%) |
| 0107 | Trabajo en día feriado o descanso |
| 0309 | Bonificación por turno nocturno (20% jornal básico) |

### Vacaciones
| Código | Descripción |
|--------|-------------|
| 0114 | Vacaciones truncas |
| 0117 | Compensación vacacional |
| 0118 | Remuneración vacacional |

## 2. Asignaciones (Códigos 0200-0299)

| Código | Descripción | Observaciones |
|--------|-------------|-------------|
| 0201 | Asignación familiar | 10% de RMV, para hijos <18 o <24 si estudian |
| 0210 | Asignación vacacional | Pago adicional en vacaciones |
| 0211 | Asignación por escolaridad | 30 jornales básicos por año |
| 0203 | Asignación por cumpleaños | No remunerativa |
| 0204 | Asignación por matrimonio | No remunerativa |
| 0205 | Asignación por nacimiento de hijos | No remunerativa |
| 0206 | Asignación por fallecimiento de familiares | No remunerativa |

## 3. Bonificaciones (Códigos 0300-0399)

| Código | Descripción | Observaciones |
|--------|-------------|-------------|
| 0301 | Bonificación por 25 y 30 años de servicios | Imponible |
| 0303 | Bonificación por producción, altura, turno, etc. | Variable según sector |
| 0304 | Bonificación por riesgo de caja | Sector financiero |
| 0309 | Bonificación por turno nocturno | 20% del jornal básico |
| 0310 | Bonificación por contacto directo con agua | Sector salud |
| 0927 | Bonificación prima textil | Sector textil |

## 4. Gratificaciones (Códigos 0400-0499)

| Código | Descripción | Observaciones |
|--------|-------------|-------------|
| 0401 | Gratificaciones (Fiestas Patrias y Navidad) | 1 remuneración completa |
| 0404 | Aguinaldos de julio y diciembre | Sector público o convenios |
| 0405 | Gratificación proporcional | Por menos de 6 meses trabajados |
| 0408 | Gratificación trabajadores pesqueros (Ley 30334) | Régimen pesquero |
| 0409 | Gratificación proporcional/trunca (pesqueros) | Aplica en cese |

## 5. Indemnizaciones (Códigos 0500-0599)

> **Nota:** Las indemnizaciones **no son remunerativas ni generan aportes**.

| Código | Descripción |
|--------|-------------|
| 0501 | Indemnización por despido injustificado |
| 0504 | Indemnización por vacaciones no gozadas |
| 0505 | Indemnización por retención indebida de CTS |

## 6. Descuentos (Códigos 0600-0699)

### Aportes Previsionales
| Código | Descripción | Observaciones |
|--------|-------------|-------------|
| 0601 | Aporte obligatorio AFP | Variable según AFP |
| 0602 | Comisión AFP | Variable según AFP |
| 0605 | Prima de seguro AFP | Variable según AFP |
| 0613 | Aporte ONP | 13% de la remuneración |

### Retenciones
| Código | Descripción |
|--------|-------------|
| 0617 | Impuesto a la renta 5ta categoría |
| 0618 | Adelanto de remuneraciones |

## 7. Conceptos Especiales (Códigos 0900-0999)

| Código | Descripción | Observaciones |
|--------|-------------|-------------|
| 0904 | Compensación por Tiempo de Servicios (CTS) | No imponible |
| 0905 | Gastos de representación | Libre disponibilidad |
| 0908 | Movilidad de libre disposición | Imponible |
| 0909 | Movilidad supeditada a asistencia | No imponible |
| 0910/0911 | Participación en utilidades | Pagada antes/después de declaración |
| 0915/0916 | Subsidios por maternidad e incapacidad | Pagados por ESSALUD |

## 8. Régimen Público (Códigos 2000-2099)

| Código | Descripción | Base Legal |
|--------|-------------|-----------|
| 2001 | Remuneración | DL 276 |
| 2004 | Bonificación familiar | DL 276 |
| 2006 | Aguinaldos | DL 276 |
| 2007 | Remuneración vacacional | DL 276 |
| 2095 | Monto Único Consolidado (MUC) | DU 038-2019 |

## Estructura de Importación PLAME

### Archivo: ffffaaaamm###########.rem

**Estructura del archivo:**
1. Tipo de documento del trabajador (Tabla 3)
2. Número de documento del trabajador
3. Código de concepto (Tabla 22)
4. Monto devengado
5. Monto pagado/descontado

**Separador:** `|` (barra vertical)

### Validaciones Importantes

- Para códigos 700s (descuentos): solo considerar monto pagado/descontado
- Para AFP (0601, 0602, 0605): régimen pensionario debe ser SPP
- Para ONP (0613): régimen pensionario debe ser SNP
- Solo microempresas REMYPE pueden usar códigos 126 ó 127

## Base Legal

- **Decreto Legislativo 276**: Régimen Laboral Público
- **Decreto Legislativo 1153**: Bonificaciones en salud
- **Ley 30003**: Régimen pesquero
- **DU 038-2019**: Monto Único Consolidado (MUC)
- **Ley 27177**: Pescadores artesanales
- **D.S. 001-97-TR**: CTS
- **Ley 26790**: ESSALUD

## Implementación en el Sistema

Este catálogo de conceptos debe implementarse en:

1. **Tabla `payroll_concepts`**: Almacenar todos los códigos SUNAT
2. **Validaciones de cálculo**: Aplicar reglas según tipo de concepto
3. **Exportación PLAME**: Generar archivos con estructura correcta
4. **Reportes legales**: Clasificar conceptos según normativa

> ✅ Esta información es fundamental para el cumplimiento de las obligaciones tributarias y laborales en Perú.