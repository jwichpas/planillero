# T-Registro: Estructura de Datos del Trabajador

Este documento resume la **estructura E5: "Datos del TRABAJADOR"** del sistema **T-Registro** del Ministerio de Trabajo y Promoción del Empleo (MTPE) y la SUNAT.

## Información General del Archivo

| Atributo | Detalle |
|--------|--------|
| **Nombre del archivo** | `RP_###########.tra` |
| **`###########`** | RUC del empleador que realiza la inscripción |
| **Separador de campos** | `|` (barra vertical) |
| **Formato de números** | Sin comas, punto decimal para decimales (máximo 2 dígitos) |

## Estructura del Archivo (29 Campos)

| Nro | Descripción | Tipo | Long. | Tabla Ref. | Observaciones |
|-----|-------------|------|-------|------------|---------------|
| 1 | Tipo de documento del trabajador | Texto | 2 | Tabla 3 | 01=DNI, 04=CE, 07=Pasaporte |
| 2 | N.° de documento del trabajador | Texto | 15 | - | Obligatorio |
| 3 | País emisor del documento | Texto | 3 | Tabla 26 | Para TD: 07 y 24 |
| 4 | Régimen Laboral | Texto | 2 | Tabla 33 | Ver regímenes laborales |
| 5 | Situación Educativa | Texto | 2 | Tabla 9 | No aplica a TT: 23, 66, 71 |
| 6 | Tipo de Trabajador | Texto | 2 | Tabla 1 | Ver tipos de trabajador |
| 7 | Tipo de Contrato | Texto | 2 | Tabla 2 | 01=Indefinido, 02=Obra |
| 8 | Tipo de Régimen de Pensiones | Texto | 2 | Tabla 4 | ONP, AFP, etc. |
| 9 | Tipo de Régimen de Salud | Texto | 2 | Tabla 5 | ESSALUD, SIS, etc. |
| 10 | Fecha de Inicio del Contrato | Fecha | - | - | dd/mm/aaaa |
| 11 | Fecha de Cese | Fecha | - | - | dd/mm/aaaa |
| 12 | Remuneración Básica Mensual | Numérico | 7,2 | - | En soles |
| 13 | Sujeto a horario nocturno | Texto | 1 | - | 1=Si, 0=No |
| 14 | Es sindicalizado | Texto | 1 | - | 1=Si, 0=No |
| 15 | Periodicidad de la remuneración | Texto | 1 | Tabla 13 | 1=Mensual, 2=Quincenal |
| 16 | Monto remuneración básica inicial | Numérico | 7,2 | - | Solo nuevos trabajadores |
| 17 | Situación | Texto | 2 | Tabla 15 | 01=Activo, 02=Cesado |
| 18 | Rentas 5ta categoría exoneradas | Texto | 1 | - | 1=Si, 0=No |
| 19 | Tipo de pago de remuneraciones | Texto | 1 | Tabla 14 | 1=Efectivo, 2=Depósito |
| 20 | Cuenta interbancaria (CCI) | Texto | 20 | - | Si tipo pago = 2 |
| 21 | Entidad financiera | Numérico | 3 | Tabla 6 | Código banco/caja |
| 22 | Tipo de cuenta | Numérico | 2 | Tabla 7 | 01=Corriente, 02=Ahorros |
| 23 | Tipo de vinculación | Texto | 2 | Tabla 8 | Relación contractual |
| 24 | Tipo de jornada | Texto | 2 | Tabla 12 | 01=Completa, 02=Parcial |
| 25 | Horas contratadas semanales | Numérico | 2 | - | Máximo 48 horas |
| 26 | Zona de trabajo | Texto | 2 | Tabla 11 | Costa, Sierra, Selva |
| 27 | Subsidio de transporte | Texto | 1 | - | 1=Si, 0=No |
| 28 | Modalidad formativa laboral | Texto | 2 | Tabla 16 | Solo personal en formación |
| 29 | RUC empleador convenio | Texto | 11 | - | Si modalidad ≠ 00 |

## Tablas Paramétricas Principales

### Tabla 1: Tipos de Trabajador
| Código | Descripción |
|--------|-------------|
| 01 | Trabajador del régimen privado |
| 02 | Trabajador del régimen público |
| 03 | Personal en formación |
| 04 | Prestador de servicios (4ta categoría) |

### Tabla 2: Tipos de Contrato
| Código | Descripción |
|--------|-------------|
| 01 | Indefinido |
| 02 | Obra o servicio determinado |
| 03 | Prácticas pre o post laborales |
| 04 | Capacitación laboral |

### Tabla 3: Tipos de Documento
| Código | Descripción |
|--------|-------------|
| 01 | DNI |
| 04 | Carné de Extranjería |
| 07 | Pasaporte |
| 09 | Carné de Solicitante de Refugio |
| 23 | Permiso Temporal de Permanencia (PTP) |
| 24 | Documento de identidad extranjero |

### Tabla 4: Régimen de Pensiones
| Código | Descripción |
|--------|-------------|
| 01 | ONP (Sistema Nacional de Pensiones) |
| 02 | AFP (Administradora de Fondos de Pensiones) |
| 03 | No afiliado |

### Tabla 5: Régimen de Salud
| Código | Descripción |
|--------|-------------|
| 01 | ESSALUD |
| 02 | SIS (Seguro Integral de Salud) |
| 03 | EPS Pago Directo |
| 05 | No asegurado |

### Tabla 33: Régimen Laboral
| Código | Descripción |
|--------|-------------|
| 01 | Régimen Laboral General (Ley 728) |
| 16 | Microempresa (REMYPE) |
| 17 | Pequeña Empresa (REMYPE) |
| 18 | Agrario Ley 27360 |
| 20 | Mineros |
| 21 | Construcción Civil |

## Validaciones Importantes

### Campos Obligatorios
- Tipo y número de documento
- Régimen laboral
- Tipo de trabajador y contrato
- Fechas de inicio
- Remuneración básica

### Validaciones Específicas
- **País emisor**: Obligatorio para pasaportes (07) y documentos extranjeros (24)
- **CCI**: Obligatorio si tipo de pago = 2 (depósito)
- **Horas semanales**: Máximo 48 horas
- **Modalidad formativa**: Solo para tipo trabajador = 03

### Campos No Aplicables
Para trabajadores con suspensión (TT: 23, 66, 71):
- No aplica situación educativa
- No aplica horario nocturno
- No aplica rentas 5ta exoneradas

## Implementación en el Sistema

### Base de Datos
```sql
-- Tabla principal de empleados
CREATE TABLE employees (
  id UUID PRIMARY KEY,
  company_id UUID REFERENCES companies(id),
  document_type VARCHAR(2) REFERENCES sunat_document_types(code),
  document_number VARCHAR(15) NOT NULL,
  country_code VARCHAR(3) REFERENCES countries(code),
  labor_regime_id UUID REFERENCES labor_regimes(id),
  -- ... otros campos según estructura T-Registro
);

-- Tablas de catálogos SUNAT
CREATE TABLE sunat_document_types (
  code VARCHAR(2) PRIMARY KEY,
  description VARCHAR(100) NOT NULL
);

CREATE TABLE sunat_labor_regimes (
  code VARCHAR(2) PRIMARY KEY,
  description VARCHAR(200) NOT NULL,
  abbreviated_description VARCHAR(50)
);
```

### Validaciones de Frontend
```typescript
interface TRegistroEmployee {
  documentType: string // Tabla 3
  documentNumber: string
  countryCode?: string // Tabla 26
  laborRegime: string // Tabla 33
  educationLevel?: string // Tabla 9
  workerType: string // Tabla 1
  contractType: string // Tabla 2
  pensionRegime: string // Tabla 4
  healthRegime: string // Tabla 5
  // ... otros campos
}

const validateTRegistroData = (employee: TRegistroEmployee): ValidationResult => {
  const errors: string[] = []
  
  // Validar país emisor para pasaportes
  if (['07', '24'].includes(employee.documentType) && !employee.countryCode) {
    errors.push('País emisor es obligatorio para pasaportes y documentos extranjeros')
  }
  
  // Validar régimen laboral
  if (!VALID_LABOR_REGIMES.includes(employee.laborRegime)) {
    errors.push('Régimen laboral no válido')
  }
  
  return { isValid: errors.length === 0, errors }
}
```

### Exportación T-Registro
```typescript
const generateTRegistroFile = (employees: Employee[]): string => {
  const lines = employees.map(emp => [
    emp.documentType,
    emp.documentNumber,
    emp.countryCode || '',
    emp.laborRegime,
    emp.educationLevel || '',
    emp.workerType,
    emp.contractType,
    emp.pensionRegime,
    emp.healthRegime,
    formatDate(emp.hireDate),
    emp.terminationDate ? formatDate(emp.terminationDate) : '',
    emp.basicSalary.toFixed(2),
    emp.nightShift ? '1' : '0',
    emp.unionized ? '1' : '0',
    emp.payrollPeriodicity,
    emp.initialBasicSalary?.toFixed(2) || '',
    emp.status,
    emp.fifthCategoryExempt ? '1' : '0',
    emp.paymentType,
    emp.bankAccount?.cci || '',
    emp.bankAccount?.entityCode || '',
    emp.bankAccount?.accountType || '',
    emp.linkType,
    emp.workdayType,
    emp.weeklyHours?.toString() || '',
    emp.workZone,
    emp.transportSubsidy ? '1' : '0',
    emp.trainingModality || '00',
    emp.agreementEmployerRuc || ''
  ].join('|'))
  
  return lines.join('\n')
}
```

## Base Legal

- **Decreto Supremo N° 018-2007-TR**: Régimen Laboral del Trabajo Agrario
- **D.S. N° 001-97-TR**: CTS
- **D.S. N° 004-2019-TR**: Régimen de la Mype
- **Resolución Ministerial N° 170-2023-TR**: Sindicatos
- **Ley 30334**: Gratificaciones en el sector pesquero

> ✅ Esta estructura es fundamental para el cumplimiento de las obligaciones de registro de trabajadores ante el MTPE y SUNAT.