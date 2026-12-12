
// 1.1 Colección CLIENTES con validador $jsonSchema e índice único por RUC
db.createCollection("clientes", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: [
        "razon_social",
        "ruc",
        "contacto",
        "estado"
      ],
      properties: {
        razon_social: {
          bsonType: "string",
          description: "Razón social del cliente"
        },
        ruc: {
          bsonType: "string",
          pattern: "^[0-9]{11}$",
          description: "RUC de 11 dígitos"
        },
        contacto: {
          bsonType: "object",
          required: [
            "direccion",
            "departamento"
          ],
          properties: {
            direccion: {
              bsonType: "string"
            },
            departamento: {
              bsonType: "string"
            },
            telefono: {
              bsonType: "string"
            },
            correo: {
              bsonType: "string"
            }
          }
        },
        estado: {
          enum: ["ACTIVO", "INACTIVO"]
        },
        fecha_registro: {
          bsonType: "date"
        }
      }
    }
  },
  validationLevel: "strict",
  validationAction: "error"
});

db.clientes.createIndex(
  { ruc: 1 },
  { unique: true }
);

// 1.2 Colección CHOFERES con subdocumento de licencia e índices únicos (DNI y número de licencia)
db.createCollection("choferes", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: [
        "nombres",
        "apellidos",
        "dni",
        "licencia",
        "estado"
      ],
      properties: {
        nombres: {
          bsonType: "string"
        },
        apellidos: {
          bsonType: "string"
        },
        dni: {
          bsonType: "string",
          pattern: "^[0-9]{8}$"
        },
        licencia: {
          bsonType: "object",
          required: [
            "numero",
            "categoria",
            "fecha_vencimiento"
          ],
          properties: {
            numero: {
              bsonType: "string"
            },
            categoria: {
              enum: ["A-IIIb", "A-IIIc"]
            },
            fecha_vencimiento: {
              bsonType: "date"
            }
          }
        },
        estado: {
          enum: [
            "ACTIVO",
            "INACTIVO",
            "SUSPENDIDO"
          ]
        }
      }
    }
  },
  validationLevel: "strict",
  validationAction: "error"
});

// Índices para que dos conductores no tengan el mismo DNI ni la misma licencia
db.choferes.createIndex(
  { dni: 1 },
  { unique: true }
);

db.choferes.createIndex(
  { "licencia.numero": 1 },
  { unique: true }
);

// 1.3 Colección VEHICULOS (tractocamiones y semirremolques) con validación condicional por tipo
db.createCollection("vehiculos", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: [
        "tipo",
        "placa",
        "marca",
        "modelo",
        "estado"
      ],
      properties: {
        tipo: {
          enum: ["TRACTOCAMION", "SEMIRREMOLQUE"]
        },
        placa: {
          bsonType: "string",
          description: "Placa única del vehículo"
        },
        marca: {
          bsonType: "string"
        },
        modelo: {
          bsonType: "string"
        },
        anio: {
          bsonType: "int"
        },
        estado: {
          enum: [
            "DISPONIBLE",
            "EN_SERVICIO",
            "MANTENIMIENTO",
            "BAJA"
          ]
        },
        caracteristicas: {
          bsonType: "object",
          required: [
            "traccion",
            "potencia_hp",
            "kilometraje_km",
            "freno_auxiliar"
          ],
          properties: {
            traccion: {
              bsonType: "string"
            },
            potencia_hp: {
              bsonType: "int"
            },
            kilometraje_km: {
              bsonType: ["double", "int", "long", "decimal"]
            },
            freno_auxiliar: {
              bsonType: "string"
            }
          }
        },
        tipo_semirremolque: {
          bsonType: "string"
        },
        propiedad: {
          enum: ["PROPIO", "ALQUILADO"]
        },
        especificaciones: {
          bsonType: "object",
          required: [
            "capacidad_carga_tn",
            "ejes"
          ],
          properties: {
            capacidad_carga_tn: {
              bsonType: ["double", "int", "decimal"]
            },
            ejes: {
              bsonType: "int"
            }
          }
        },
        proveedor: {
          bsonType: "object",
          required: [
            "razon_social",
            "ruc"
          ],
          properties: {
            razon_social: {
              bsonType: "string"
            },
            ruc: {
              bsonType: "string",
              pattern: "^[0-9]{11}$"
            }
          }
        }
      },
      oneOf: [
        {
          properties: {
            tipo: {
              enum: ["TRACTOCAMION"]
            }
          },
          required: ["caracteristicas"]
        },
        {
          properties: {
            tipo: {
              enum: ["SEMIRREMOLQUE"]
            }
          },
          required: [
            "tipo_semirremolque",
            "propiedad",
            "especificaciones"
          ],
          oneOf: [
            {
              properties: {
                propiedad: {
                  enum: ["PROPIO"]
                }
              },
              not: {
                required: ["proveedor"]
              }
            },
            {
              properties: {
                propiedad: {
                  enum: ["ALQUILADO"]
                }
              },
              required: ["proveedor"]
            }
          ]
        }
      ]
    }
  },
  validationLevel: "strict",
  validationAction: "error"
});

// Índice único para las placas
db.vehiculos.createIndex(
  { placa: 1 },
  { unique: true }
);

// 1.4 Colección ACOPLAMIENTOS (relación tractocamión - semirremolque)
db.createCollection("acoplamientos", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: [
        "tractocamion_id",
        "semirremolque_id",
        "fecha_inicio",
        "fecha_fin"
      ],
      properties: {
        tractocamion_id: {
          bsonType: "objectId",
          description: "Referencia al documento del tractocamion"
        },
        semirremolque_id: {
          bsonType: "objectId",
          description: "Referencia al documento del semirremolque"
        },
        fecha_inicio: {
          bsonType: "date"
        },
        fecha_fin: {
          bsonType: ["date", "null"]
        }
      }
    }
  },
  validationLevel: "strict",
  validationAction: "error"
});

// Un tractocamión no puede tener dos acoplamientos vigentes (fecha_fin: null) a la vez
db.acoplamientos.createIndex(
  { tractocamion_id: 1 },
  {
    unique: true,
    partialFilterExpression: {
      fecha_fin: null
    }
  }
);

// Un semirremolque tampoco puede estar acoplado a dos tractocamiones a la vez
db.acoplamientos.createIndex(
  { semirremolque_id: 1 },
  {
    unique: true,
    partialFilterExpression: {
      fecha_fin: null
    }
  }
);

// ======================================================================
// 2. OPERACIONES DML
// ======================================================================

// ---- A. INSERCIÓN DE DATOS ----

// A.1 Insertar clientes
db.clientes.insertMany([
  {
    razon_social: "DISTRIBUIDORA SUR PERU S.A.C.",
    ruc: "20451289631",
    contacto: {
      direccion: "Parque Industrial Rio Seco Mz C Lt 12",
      departamento: "Arequipa",
      telefono: "959842110",
      correo: "despachos@distsurperu.pe"
    },
    estado: "ACTIVO",
    fecha_registro: ISODate("2024-03-10")
  },
  {
    razon_social: "AGROINDUSTRIAS DEL VALLE TACNA E.I.R.L.",
    ruc: "20532987410",
    contacto: {
      direccion: "Av. Industrial 1420, Pocollay",
      departamento: "Tacna",
      telefono: "952410338",
      correo: "operaciones@agrovalletacna.com"
    },
    estado: "ACTIVO",
    fecha_registro: ISODate("2024-05-22")
  },
  {
    razon_social: "CONSTRUCTORA ALTIPLANO S.R.L.",
    ruc: "20455812093",
    contacto: {
      direccion: "Calle Los Alamos 310",
      departamento: "Moquegua",
      telefono: "953774120",
      correo: "compras@constaltiplano.pe"
    },
    estado: "INACTIVO",
    fecha_registro: ISODate("2023-11-05")
  }
]);

// A.2 Insertar choferes
db.choferes.insertMany([
  {
    nombres: "Carlos Alberto",
    apellidos: "Mamani Quispe",
    dni: "41859632",
    licencia: {
      numero: "H41859632",
      categoria: "A-IIIc",
      fecha_vencimiento: ISODate("2028-06-15")
    },
    estado: "ACTIVO"
  },
  {
    nombres: "Jorge Luis",
    apellidos: "Condori Huanca",
    dni: "43920184",
    licencia: {
      numero: "H43920184",
      categoria: "A-IIIc",
      fecha_vencimiento: ISODate("2027-11-20")
    },
    estado: "ACTIVO"
  },
  {
    nombres: "Miguel Angel",
    apellidos: "Paredes Ticona",
    dni: "45102938",
    licencia: {
      numero: "H45102938",
      categoria: "A-IIIb",
      fecha_vencimiento: ISODate("2027-03-10")
    },
    estado: "ACTIVO"
  },
  {
    nombres: "Roberto",
    apellidos: "Choquehuanca Apaza",
    dni: "40771234",
    licencia: {
      numero: "H40771234",
      categoria: "A-IIIc",
      fecha_vencimiento: ISODate("2026-12-30")
    },
    estado: "SUSPENDIDO"
  }
]);

// A.3 Insertar vehículos (2 tractocamiones y 4 semirremolques)
db.vehiculos.insertMany([
  // TRACTOCAMIONES
  {
    tipo: "TRACTOCAMION",
    placa: "V8K-912",
    marca: "VOLVO",
    modelo: "FH 540",
    anio: 2021,
    estado: "DISPONIBLE",
    caracteristicas: {
      traccion: "6x4",
      potencia_hp: 540,
      kilometraje_km: 185200.5,
      freno_auxiliar: "Retardador Hidraulico VEB+"
    }
  },
  {
    tipo: "TRACTOCAMION",
    placa: "V9M-845",
    marca: "SCANIA",
    modelo: "R500 A6x4",
    anio: 2022,
    estado: "DISPONIBLE",
    caracteristicas: {
      traccion: "6x4",
      potencia_hp: 500,
      kilometraje_km: 142100.0,
      freno_auxiliar: "Scania Retarder Opticruise"
    }
  },
  // SEMIRREMOLQUES
  {
    tipo: "SEMIRREMOLQUE",
    placa: "V1A-981",
    marca: "RANDON",
    modelo: "SR CA 03",
    anio: 2021,
    estado: "DISPONIBLE",
    tipo_semirremolque: "Plataforma",
    propiedad: "PROPIO",
    especificaciones: {
      capacidad_carga_tn: 32,
      ejes: 3
    }
  },
  {
    tipo: "SEMIRREMOLQUE",
    placa: "V2B-974",
    marca: "FACCHINI",
    modelo: "Furgon Seco 3E",
    anio: 2022,
    estado: "DISPONIBLE",
    tipo_semirremolque: "Furgon cerrado",
    propiedad: "PROPIO",
    especificaciones: {
      capacidad_carga_tn: 30,
      ejes: 3
    }
  },
  {
    tipo: "SEMIRREMOLQUE",
    placa: "C4T-990",
    marca: "LIBRELATO",
    modelo: "Tolva Granelera",
    anio: 2023,
    estado: "DISPONIBLE",
    tipo_semirremolque: "Tolva encapsulada",
    propiedad: "ALQUILADO",
    especificaciones: {
      capacidad_carga_tn: 35,
      ejes: 3
    },
    proveedor: {
      razon_social: "ALQUILERES DEL SUR S.A.C.",
      ruc: "20501984512"
    }
  },
  {
    tipo: "SEMIRREMOLQUE",
    placa: "B8P-965",
    marca: "GUERRA",
    modelo: "Cama Baja 3E",
    anio: 2020,
    estado: "BAJA",
    tipo_semirremolque: "Cama baja maquinaria",
    propiedad: "ALQUILADO",
    especificaciones: {
      capacidad_carga_tn: 40,
      ejes: 3
    },
    proveedor: {
      razon_social: "MAQUINARIAS Y REMOLQUES MISTI E.I.R.L.",
      ruc: "20489123410"
    }
  }
]);

// A.4 Registrar los acoplamientos vigentes (se buscan primero los vehículos por placa)
const tracto1 = db.vehiculos.findOne({
  placa: "V8K-912",
  tipo: "TRACTOCAMION"
});
const tracto2 = db.vehiculos.findOne({
  placa: "V9M-845",
  tipo: "TRACTOCAMION"
});
const semi1 = db.vehiculos.findOne({
  placa: "V1A-981",
  tipo: "SEMIRREMOLQUE"
});
const semi2 = db.vehiculos.findOne({
  placa: "V2B-974",
  tipo: "SEMIRREMOLQUE"
});
// Verificar que los cuatro vehículos existan
if (!tracto1 || !tracto2 || !semi1 || !semi2) {
  throw new Error("No se encontraron todos los vehículos necesarios.");
}

db.acoplamientos.insertMany([
  {
    tractocamion_id: tracto1._id,
    semirremolque_id: semi1._id,
    fecha_inicio: ISODate("2026-12-01"),
    fecha_fin: null
  },
  {
    tractocamion_id: tracto2._id,
    semirremolque_id: semi2._id,
    fecha_inicio: ISODate("2026-12-01"),
    fecha_fin: null
  }
]);

// ---- B. CONSULTA DE DATOS ----
db.acoplamientos.aggregate([
  { $match: { fecha_fin: null } },
  {
    $facet: {
      tractocamiones_vigentes: [
        {
          $lookup: {
            from: "vehiculos",
            localField: "tractocamion_id",
            foreignField: "_id",
            as: "tracto"
          }
        },
        {
          $lookup: {
            from: "vehiculos",
            localField: "semirremolque_id",
            foreignField: "_id",
            as: "semi"
          }
        },
        {
          $project: {
            _id: 0,
            placa_tracto: { $arrayElemAt: ["$tracto.placa", 0] },
            placa_semi: { $arrayElemAt: ["$semi.placa", 0] },
            tipo_carga: { $arrayElemAt: ["$semi.tipo_semirremolque", 0] },
            capacidad_tn: { $arrayElemAt: ["$semi.especificaciones.capacidad_carga_tn", 0] }
          }
        }
      ],

      // 2. Semirremolques disponibles 
      semirremolques_libres: [
        {
          $lookup: {
            from: "vehiculos",
            localField: "semirremolque_id",
            foreignField: "_id",
            as: "s"
          }
        },
        {
          $group: {
            _id: null,
            ocupados: { $addToSet: { $arrayElemAt: ["$s.placa", 0] } }
          }
        },
        {
          $lookup: {
            from: "vehiculos",
            pipeline: [
              { $match: { tipo: "SEMIRREMOLQUE", estado: "DISPONIBLE" } },
              { $group: { _id: null, placas: { $addToSet: "$placa" } } }
            ],
            as: "disp"
          }
        },
        {
          $project: {
            _id: 0,
            placas_libres: {
              $setDifference: [
                { $arrayElemAt: ["$disp.placas", 0] },
                "$ocupados"
              ]
            }
          }
        }
      ],

      // 3. Choferes disponibles
      choferes_habilitados: [
        { $limit: 1 },
        {
          $lookup: {
            from: "choferes",
            pipeline: [
              {
            $match: {
        estado: "ACTIVO",
 "licencia.fecha_vencimiento": { $gt: new Date() }
             }   },
              {
   $group: {
               _id: "$licencia.categoria",
              total: { $sum: 1 },
              conductores: {                    $push: {
                nombre: { $concat: ["$nombres", " ", "$apellidos"] },
                 dni: "$dni"
                brevete: "$licencia.numero"
                    }
                  }
                }
              }
            ],
            as: "lista"
          }
        },
        { $unwind: "$lista" },
        { $replaceRoot: { newRoot: "$lista" } }
      ],

      // 4. Clientes activos
      clientes_activos_region: [
        { $limit: 1 },
        {
          $lookup: {
            from: "clientes",
            pipeline: [
              { $match: { estado: "ACTIVO" } },
              {
                $group: {
                  _id: "$contacto.departamento",
                  empresas: { $addToSet: "$razon_social" },
                  rucs: { $addToSet: "$ruc" }
                }
              },
              {
                $project: {
                  _id: 0,
                  departamento: "$_id",
                  cantidad_clientes: { $size: "$empresas" },
                  empresas: 1,
                  rucs: 1
                }
              }
            ],
            as: "regiones"
          }
        },
        { $unwind: "$regiones" },
        { $replaceRoot: { newRoot: "$regiones" } }
      ]
    }
  }
]).pretty();


// C. ACTUALIZACIÓN DE DATOS

// C.1 Actualizar información de contacto de un cliente.
db.clientes.updateOne(
  {
    ruc: "20451289631",
    estado: "ACTIVO"
  },
  {
    $set: {
      "contacto.telefono": "958721640",
      "contacto.correo": "logistica@distsurperu.pe",
      "contacto.direccion": "Parque Industrial Rio Seco Mz C Lt 15"
    },
    $currentDate: {
      fecha_actualizacion: true
    }
  }
);


// C.2 Actualizar varios choferes que requieren revisión documental.
db.choferes.updateMany(
  {
    estado: "ACTIVO",
    "licencia.fecha_vencimiento": {
      $lt: ISODate("2028-01-01")
    }
  },
  {
    $set: {
      revision_documentaria: "PENDIENTE",
      observacion: "Programar revisión de vigencia de licencia"
    }
  }
);


// C.3 Incrementar el kilometraje de un tractocamión.
db.vehiculos.updateOne(
  {
    placa: "V8K-912",
    tipo: "TRACTOCAMION",
    estado: "DISPONIBLE",
    "caracteristicas.kilometraje_km": {
      $lt: 200000
    }
  },
  {
    $inc: {
      "caracteristicas.kilometraje_km": 1250.5
    },
    $set: {
      ultima_actualizacion: "REGISTRO DE RECORRIDO"
    }
  }
);


// C.4 Actualizar la información de un acoplamiento 
const acoplamientoVerificar = db.acoplamientos.findOne({
  tractocamion_id: tracto1._id,
  semirremolque_id: semi1._id,
  fecha_fin: null
});

if (acoplamientoVerificar) {
  db.acoplamientos.updateOne(
    {
      _id: acoplamientoVerificar._id,
      fecha_fin: null
    },
    {
      $set: {
        observacion: "Acoplamiento verificado para operaciones de transporte"
      },
      $currentDate: {
        fecha_verificacion: true
      }
    }
  );
}

// D. ELIMINACIÓN DE DATOS

// D.1 Eliminar clientes inactivos registrados antes del año 2024.
db.clientes.deleteMany(
  {
    estado: "INACTIVO",
    fecha_registro: {
      $lt: ISODate("2024-01-01")
    }
  }
);


// D.2 Eliminar un registro de chofer suspendido.
db.choferes.deleteOne(
  {
    dni: "40771234",
    estado: "SUSPENDIDO"
  }
);


// D.3 Eliminar un semirremolque dado de baja.
const semiBaja = db.vehiculos.findOne({
  placa: "B8P-965",
  tipo: "SEMIRREMOLQUE",
  estado: "BAJA"
});

if (semiBaja) {
  const acoplamientoActivo = db.acoplamientos.findOne({
    semirremolque_id: semiBaja._id,
    fecha_fin: null
  });

  if (!acoplamientoActivo) {
    db.vehiculos.deleteOne({
      _id: semiBaja._id,
      estado: "BAJA"
    });
  } else {
    print("No se puede eliminar: el semirremolque tiene un acoplamiento vigente.");
  }
}


// D.4 Eliminar acoplamientos históricos finalizados
db.acoplamientos.deleteMany(
  {
    fecha_fin: {
      $type: "date",
      $lt: ISODate("2025-01-01")
    }
  }
);


